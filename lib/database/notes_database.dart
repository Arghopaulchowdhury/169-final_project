import 'package:supabase_flutter/supabase_flutter.dart';

class NotesDatabase {
  final table = Supabase.instance.client.from(
    'notes',
  ); //supabase e table ekta o create kore ashchhi
  //insert
  Future<void> createNotes(String content) async {
    await table.insert({'content': content});
  }

  //update
  //update kori condition er upor base kore
  Future<void> updateNotes(dynamic noteId, String content) async {
    await table.update({'content': content}).eq('id', noteId);
  }
  /*
  id marks
  1   80
  */

  //delete
  Future<void> deleteNotes(dynamic noteId) async {
    await table.delete().eq('id', noteId);
  }
}
