import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final directory = await getApplicationDocumentsDirectory();
    final path = '${directory.path}/my_database.db';

    databaseFactory = databaseFactoryFfi;

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE VIRTUAL TABLE my_table USING fts5(
            title, 
            content
          )
        ''');
      },
    );
  }

  Future<void> insertData(String title, String content) async {
    final db = await database;
    await db.insert('my_table', {'title': title, 'content': content}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, dynamic>>> search(String query) async {
    try {
      final db = await database;
      final res = await db.query('my_table', where: 'my_table MATCH ?', whereArgs: [query]);
      debugPrint('res found: $res');
      return res;
    } on Exception catch (e) {
      debugPrint('error searching: $e');
      rethrow;
    }
  }
}

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'SQLite FTS Example', theme: ThemeData(primarySwatch: Colors.blue), home: MyHomePage());
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key});

  @override
  _MyHomePageState createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _searchResults = [];

  void _insertData() async {
    try {
      await _databaseHelper.insertData(_titleController.text, _contentController.text);
      _titleController.clear();
      _contentController.clear();
      debugPrint('inserted data');
    } on Exception catch (e) {
      debugPrint('error inserting: $e');
    }
    // _fetchSearchResults();
  }

  void _fetchSearchResults() async {
    final results = await _databaseHelper.search(_searchController.text);
    setState(() {
      _searchResults = results;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('SQLite FTS Example')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(controller: _titleController, decoration: InputDecoration(labelText: 'Title')),
            TextField(controller: _contentController, decoration: InputDecoration(labelText: 'Content')),
            ElevatedButton(onPressed: _insertData, child: Text('Insert Data')),
            TextField(controller: _searchController, decoration: InputDecoration(labelText: 'Search')),
            ElevatedButton(onPressed: _fetchSearchResults, child: Text('Search Data')),
            Expanded(
              child: ListView.builder(
                itemCount: _searchResults.length,
                itemBuilder: (context, index) {
                  return ListTile(
                    title: Text(_searchResults[index]['title']),
                    subtitle: Text(_searchResults[index]['content']),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
