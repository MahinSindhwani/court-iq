/// The signed-in user. Our own type, so the app never sees Firebase's User.
class AppUser {
  const AppUser({required this.uid, required this.email});

  final String uid;
  final String email;
}
