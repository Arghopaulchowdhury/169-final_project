//authentication korchhi supabase er madhyome ,jeta ekta backend service...font end theke just request pathabo ekhane call kore
import 'package:supabase_flutter/supabase_flutter.dart';

class Auth {
  final SupabaseClient _supabase =
      Supabase.instance.client; //_supabase built in method na

  //sign in
  Future<AuthResponse> signInWithEmailPassword(
    String email,
    String password,
  ) //signInWithEmailPassword ekta method(built in na)
  async {
    return await _supabase.auth.signInWithPassword(
      //signInWithPassword built in method
      email: email,
      password: password,
    ); //async use korle await use korte hoy
  } //future e response pabo tai "async" use korsi

  //sign up
  Future<AuthResponse> signUpWithEmailPassword(
    String email,
    String password,
  ) //signInWithEmailPassword ekta method(built in na)
  async {
    return await _supabase.auth.signUp(
      //signInWithPassword built in method
      email: email,
      password: password,
    ); //async use korle await use korte hoy
  } //future e response pabo tai "async" use korsi

  //sign out
  Future<void> signOut() async {
    //kichhu return korbe na tai void
    return await _supabase.auth.signOut();
  }

  String? getCurrentUserEmail() {
    final session = _supabase.auth.currentSession;
    final user = session?.user;
    return user?.email;
  }
}
