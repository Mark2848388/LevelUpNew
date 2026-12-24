import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

class AuthService {
  final SupabaseClient _db = Supabase.instance.client;
  Stream<AuthState> get authStateChanges => _db.auth.onAuthStateChange;
  User? get currentUser => _db.auth.currentUser;

  Future<UserModel?> signUp({required String email,required String password,required String displayName}) async {
    final response=await _db.auth.signUp(email:email,password:password,data:{'display_name':displayName});
    final user=response.user;
    if(user==null || response.session==null) return null;
    for(var i=0;i<4;i++){
      final row=await _db.from('profiles').select().eq('id',user.id).maybeSingle();
      if(row!=null) return UserModel.fromMap(row);
      await Future.delayed(const Duration(milliseconds:350));
    }
    return null;
  }
  Future<UserModel?> signIn({required String email,required String password}) async {
    final response=await _db.auth.signInWithPassword(email:email,password:password);
    final user=response.user;
    if(user==null) return null;
    final row=await _db.from('profiles').select().eq('id',user.id).single();
    return UserModel.fromMap(row);
  }
  Future<void> signOut()=>_db.auth.signOut();
  Future<UserModel?> getUser(String uid) async {
    final row=await _db.from('profiles').select().eq('id',uid).maybeSingle();
    return row==null?null:UserModel.fromMap(row);
  }
  Stream<UserModel?> userStream(String uid)=>_db.from('profiles').stream(primaryKey:['id']).eq('id',uid).map((rows)=>rows.isEmpty?null:UserModel.fromMap(rows.first));
}
