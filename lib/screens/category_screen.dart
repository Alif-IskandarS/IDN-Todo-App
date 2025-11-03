import 'package:flutter/material.dart';
import '../models/note.dart';
import '../database/database_helper.dart';
import '../widgets/note_list.dart';
import '../widgets/loading_indicator.dart';
import 'add_edit_note_screen.dart';
import 'note_detail_screen.dart';
import 'home_screen.dart';
import 'complete_screen.dart';
import 'settings_screen.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  List<Note> _notes = [];
  bool _isLoading = true;
  final DatabaseHelper _databaseHelper = DatabaseHelper();
  String _selectedCategory = 'Semua';

  final List<String> _categories = [
    'Semua',
    'Umum',
    'Pekerjaan',
    'Pribadi',
    'Belanja',
    'Kesehatan',
    'Prioritas'
  ];

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    print('🔄 Loading notes for category: $_selectedCategory...');
    setState(() {
      _isLoading = true;
    });

    try {
      final allNotes = await _databaseHelper.getNotes();
      List<Note> filteredNotes;

      if (_selectedCategory == 'Semua') {
        filteredNotes = allNotes.where((note) => !note.isCompleted).toList();
      } else if (_selectedCategory == 'Prioritas') {
        // Filter notes with label 'Prioritas' and not completed
        filteredNotes = allNotes
            .where((note) => note.label == 'Prioritas' && !note.isCompleted)
            .toList();
      } else {
        filteredNotes = allNotes
            .where(
                (note) => note.label == _selectedCategory && !note.isCompleted)
            .toList();
      }

      setState(() {
        _notes = filteredNotes;
        _isLoading = false;
      });

      print(
          '✅ Successfully loaded ${filteredNotes.length} incomplete notes for category $_selectedCategory');
    } catch (e) {
      print('❌ Error loading notes: $e');
      setState(() {
        _isLoading = false;
      });
      _showError('Gagal memuat catatan');
    }
  }

  void _addNote() async {
    print('➕ Adding new note...');
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const AddEditNoteScreen(),
      ),
    );

    if (result != null && mounted) {
      try {
        final newNote = Note(
          title: result['title'] ?? 'No Title',
          description: result['description'] ?? 'No Description',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          label: result['label'] ?? 'Umum',
          color: result['color'] ?? '#2196F3',
          imagePath: result['imagePath'],
        );

        final id = await _databaseHelper.insertNote(newNote);
        newNote.id = id;

        print('✅ Note saved with ID: $id');

        if (mounted) {
          _loadNotes();
          _showSuccess('✅ Catatan berhasil ditambahkan');
        }
      } catch (e) {
        print('❌ Error adding note: $e');
        _showError('Gagal menambah catatan: $e');
      }
    }
  }

  void _viewNote(Note note) async {
    print('👁️ Viewing note: ${note.title}');
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => NoteDetailScreen(note: note),
      ),
    );

    if (result == 'edit' && mounted) {
      _editNote(note);
    } else if (result == 'deleted' && mounted) {
      setState(() {
        _notes.removeWhere((n) => n.id == note.id);
      });
      _showSuccess('🗑️ Catatan "${note.title}" dihapus');
    }

    if (mounted) {
      _loadNotes();
    }
  }

  void _editNote(Note note) async {
    print('✏️ Editing note: ${note.title}');
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AddEditNoteScreen(note: note),
      ),
    );

    if (result != null && mounted) {
      try {
        final updatedNote = Note(
          id: note.id,
          title: result['title'] ?? note.title,
          description: result['description'] ?? note.description,
          createdAt: note.createdAt,
          updatedAt: DateTime.now(),
          label: result['label'] ?? note.label,
          color: result['color'] ?? note.color,
          imagePath: result['imagePath'] ?? note.imagePath,
          isCompleted: note.isCompleted,
        );

        await _databaseHelper.updateNote(updatedNote);

        setState(() {
          final index = _notes.indexWhere((n) => n.id == note.id);
          if (index != -1) {
            _notes[index] = updatedNote;
          }
        });

        _showSuccess('✅ Catatan berhasil diperbarui');
      } catch (e) {
        print('❌ Error updating note: $e');
        _showError('Gagal memperbarui catatan: $e');
      }
    }
  }

  void _deleteNote(Note note) async {
    try {
      await _databaseHelper.deleteNote(note.id!);

      setState(() {
        _notes.removeWhere((n) => n.id == note.id);
      });

      if (mounted) {
        _showSuccess('🗑️ Catatan dihapus');
      }
    } catch (e) {
      print('❌ Error deleting note: $e');
      if (mounted) {
        _showError('Gagal menghapus catatan: $e');
      }
    }
  }

  void _toggleComplete(Note note, bool isCompleted) async {
    try {
      final updatedNote = Note(
        id: note.id,
        title: note.title,
        description: note.description,
        createdAt: note.createdAt,
        updatedAt: DateTime.now(),
        isCompleted: isCompleted,
        imagePath: note.imagePath,
        label: note.label,
        color: note.color,
      );

      await _databaseHelper.updateNote(updatedNote);

      setState(() {
        if (isCompleted) {
          // Remove from list since completed notes should not be shown on category screen
          _notes.removeWhere((n) => n.id == note.id);
        } else {
          // Update the note in the list
          final index = _notes.indexWhere((n) => n.id == note.id);
          if (index != -1) {
            _notes[index] = updatedNote;
          }
        }
      });
    } catch (e) {
      print('❌ Error toggling complete: $e');
      if (mounted) {
        _showError('Gagal mengubah status: $e');
      }
    }
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _onItemTapped(int index) {
    switch (index) {
      case 0:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const HomeScreen(),
          ),
        );
        break;
      case 1:
        // Already on categories screen
        break;
      case 2:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const CompleteScreen(),
          ),
        );
        break;
      case 3:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => const SettingsScreen(),
          ),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF8FBFB),
      appBar: AppBar(
        title: const Text(
          'Kategori Catatan',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Color(0xFFF8FBFB),
        foregroundColor: Colors.black,
        elevation: 0,
        toolbarHeight: 60,
        actions: [
          if (_notes.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.refresh, size: 28),
              iconSize: 28,
              onPressed: _loadNotes,
              tooltip: 'Refresh',
            ),
        ],
      ),
      body: Column(
        children: [
          // Category Filter
          Container(
            height: 60,
            margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final category = _categories[index];
                final isSelected = category == _selectedCategory;
                return Container(
                  margin: const EdgeInsets.only(right: 8.0),
                  child: FilterChip(
                    label: Text(category),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = category;
                      });
                      _loadNotes();
                    },
                    backgroundColor: Colors.grey.shade100,
                    selectedColor: Colors.blue.shade100,
                    checkmarkColor: Colors.blue,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.blue : Colors.black,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                );
              },
            ),
          ),

          // Notes Count
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Catatan $_selectedCategory (${_notes.length})',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade600,
                ),
              ),
            ),
          ),

          // Notes List
          Expanded(
            child: _isLoading
                ? const LoadingIndicator()
                : _notes.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _selectedCategory == 'Semua'
                                  ? Icons.note_add
                                  : Icons.category,
                              size: 80,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 24),
                            Text(
                              _selectedCategory == 'Semua'
                                  ? 'Belum ada catatan'
                                  : 'Belum ada catatan di kategori $_selectedCategory',
                              style: TextStyle(
                                fontSize: 22,
                                color: Colors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _selectedCategory == 'Semua'
                                  ? 'Tap tombol + untuk menambah catatan baru'
                                  : 'Pilih kategori lain atau tambah catatan baru',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadNotes,
                        child: NoteList(
                          notes: _notes,
                          onTap: _viewNote,
                          onDelete: _deleteNote,
                          onToggleComplete: _toggleComplete,
                        ),
                      ),
          ),
        ],
      ),
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 8.0,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: <Widget>[
            IconButton(
              icon: const Icon(Icons.home),
              onPressed: () => _onItemTapped(0),
              tooltip: 'Home',
            ),
            IconButton(
              icon: const Icon(Icons.folder),
              onPressed: () => _onItemTapped(1),
              tooltip: 'Categories',
              color: Colors.blue,
            ),
            const SizedBox(width: 48), // Space for the FAB
            IconButton(
              icon: const Icon(Icons.check_circle),
              onPressed: () => _onItemTapped(2),
              tooltip: 'Completed',
            ),
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () => _onItemTapped(3),
              tooltip: 'Settings',
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addNote,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        tooltip: 'Tambah Catatan',
        child: const Icon(Icons.add),
        elevation: 4,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }
}
