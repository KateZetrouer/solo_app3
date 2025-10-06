import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// Fetch one Album by ID from jsonplaceholder
Future<Album> fetchAlbum(int id) async {
  // Build the request URL like: https://jsonplaceholder.typicode.com/albums/5
  final uri = Uri.parse('https://rickandmortyapi.com/api/character/$id');

  // Perform GET request with a 10-second timeout
  final res = await http.get(uri).timeout(const Duration(seconds: 10));

  if (res.statusCode == 200) {
    // Parse the JSON body into a Dart map, then into an Album object
    return Album.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  } else {
    // If server response wasn’t 200, throw an exception
    throw Exception('Failed to load album (HTTP ${res.statusCode})');
  }
}

/// Simple Dart model for an Album record
class Album {
  // New album for unique api
  final int id;
  final String name;
  final String status;
  final String species; 
  final String image;

  const Album({required this.id, required this.name, required this.status, required this.species, required this.image});

  /// Factory constructor to build an Album from JSON
  factory Album.fromJson(Map<String, dynamic> json) {
    // Pattern matching ensures keys exist and types are correct
    return switch (json) {
      // Updated to match new requirements
      {'id': int id, 'name': String name, 'status': String status, 'species': String species, 'image': String image} =>
        Album(id: id, name: name, status: status, species: species, image: image),
      _ => throw const FormatException('Unexpected JSON shape for Album'),
    };
  }
}

void main() => runApp(const MaterialApp(home: MyApp()));

/// Root widget (needs to be stateful so we can track current album id)
class MyApp extends StatefulWidget {
  const MyApp({super.key});
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // API has albums 1 through 826
  static const int minId = 1;
  static const int maxId = 826;

  // Track the current album id
  int _currentId = minId;

  // Hold the current fetch operation
  late Future<Album> _futureAlbum;

  // Track whether we are in the middle of a fetch
  bool _loading = false;

  // Favorites set 
  Set<int> _favorites = {};

  @override
  void initState() {
    super.initState();
    // Fetch the very first album at startup
    _futureAlbum = fetchAlbum(_currentId);
  }

  /// Helper to load any given id and update state
  void _loadId(int id) {
    setState(() {
      // Clamp ID within range
      _currentId = id.clamp(minId, maxId);
      _loading = true;

      // Start fetching. whenComplete runs after success OR error.
      _futureAlbum = fetchAlbum(_currentId).whenComplete(() {
        if (mounted) {
          setState(() {
            _loading = false;
          });
        }
      });
    });
  }

  /// Go forward to the next album (wrap at max → min)
  void _next() {
    final nextId = (_currentId + 1) > maxId ? minId : _currentId + 1;
    _loadId(nextId);
  }

  /// Go backward to the previous album (wrap at min → max)
  void _prev() {
    final prevId = (_currentId - 1) < minId ? maxId : _currentId - 1;
    _loadId(prevId);
  }

  // Adding and Removing Favorites
  void _addOrRemoveFavorite(int id) {
    setState(() {
      if (_favorites.contains(id)) {
        _favorites.remove(id);
      } else {
        _favorites.add(id);
      }
      print('Favorites: $_favorites');
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Albums Prev/Next Demo',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.deepPurple),
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Albums Demo'),
          actions: [
          // Jump to id feature
          IconButton(
            // home page search button
            icon: const Icon(Icons.search),
            tooltip: 'Jump to ID',
            onPressed: () async {
              // Pop up search bar 
              final controller = TextEditingController(text: '$_currentId');
              final result = await showDialog<int>(
                context: context,
                builder: (context) {
                  return AlertDialog(
                    title: const Text('Go to product'),
                    content: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: TextField(
                          controller: controller,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            hintText: 'Enter ID (1-826)',
                            filled: true,
                            fillColor: Colors.grey,
                          ),
                        autofocus: true,
                      ),
                    ),
                  ),
                  // Options for search bar
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  TextButton(
                    onPressed: () {
                      final input = int.tryParse(controller.text);
                      if (input != null) {
                        Navigator.pop(context, input);
                      }
                    },
                  child: const Text('Go'),
                ),
              ],
            );
          }, 
        ); 
      if (result != null) {
        _loadId(result);
      }
    },
  ),

            // Prev button in the AppBar
            IconButton(
              onPressed: _loading ? null : _prev,
              tooltip: 'Previous album',
              icon: const Icon(Icons.navigate_before),
            ),
            // Next button in the AppBar
            IconButton(
              onPressed: _loading ? null : _next,
              tooltip: 'Next album',
              icon: const Icon(Icons.navigate_next),
            ),
          ],
        ),
        body: Center(
          // FutureBuilder listens to our _futureAlbum
          child: FutureBuilder<Album>(
            future: _futureAlbum,
            builder: (context, snapshot) {
              // While loading, show a spinner
              if (snapshot.connectionState == ConnectionState.waiting || _loading) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Loading'),
                    ],
                  ),
                );  
              }

              // If there was an error, show it + Retry button
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Error failed to load product: #$_currentId.\n${snapshot.error}', textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => _loadId(_currentId),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }

              // Success: render album data inside a Card
              final album = snapshot.data!;
              return Card(
                margin: const EdgeInsets.all(16),
                child: ListTile(
                  leading: Image.network(album.image, width: 56, height: 56), // show image
                  title: Text(album.name),                          // show name
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Status: ${album.status}'), // show status
                      Text('Species: ${album.species}'), // show species
                    ],
                  ),
                  // Next button at row level for convenience
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // favorite button
                      IconButton(
                        icon: Icon(
                          _favorites.contains(album.id) ? Icons.star: Icons.star_border,
                          color: _favorites.contains(album.id) ? Colors.yellowAccent : null,
                        ),
                        onPressed: () => _addOrRemoveFavorite(album.id),
                      ),
                      FilledButton(
                        onPressed: _loading ? null : _next,
                        child: const Text('Next'),
                      )
                    ],
                  )
                ),
              );
            },
          ),
        ),
        // Bottom bar with both Prev and Next buttons
        bottomNavigationBar: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              FilledButton(
                onPressed: _loading ? null : _prev,
                child: const Text('Prev'),
              ),
              FilledButton(
                onPressed: _loading ? null : _next,
                child: const Text('Next'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}