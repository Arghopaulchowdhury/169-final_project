import 'package:supabase_flutter/supabase_flutter.dart';

class NotesDatabase {
  final table = Supabase.instance.client.from('notes');

  // Insert new note
  Future<void> createNotes(String content) async {
    await table.insert({'content': content});
  }

  // Delete note
  Future<void> deleteNote(int id) async {
    await table.delete().eq('id', id);
  }

  // Update note
  Future<void> updateNote(int id, String newContent) async {
    await table.update({'content': newContent}).eq('id', id);
  }
}
