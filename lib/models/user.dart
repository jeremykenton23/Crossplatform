import 'package:flutter/material.dart';

class User {
  final String id;
  final String email;
  final String name;
  final List<String> teamIds;
  final bool isAdmin;
  final bool isSuperAdmin; // Nieuwe eigenschap voor super admin

  User({
    required this.id,
    required this.email,
    required this.name,
    required this.teamIds,
    required this.isAdmin,
    this.isSuperAdmin = false,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      email: json['email'],
      name: json['name'],
      teamIds: List<String>.from(json['teamIds']),
      isAdmin: json['isAdmin'],
      isSuperAdmin: json['isSuperAdmin'] ?? false,
    );
  }
}

class UserProvider with ChangeNotifier {
  User? _currentUser;
  bool _isLoading = false;

  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      await Future.delayed(Duration(seconds: 2));

      if (email == 'admin@example.com' && password == 'password') {
        _currentUser = User(
          id: '1',
          email: email,
          name: 'Super Admin',
          teamIds: ['1', '2'],
          isAdmin: true,
          isSuperAdmin: true, // Super admin kan alle teams zien/beheren
        );
        _isLoading = false;
        notifyListeners();
        return true;
      } else if (email == 'user@example.com' && password == 'password') {
        _currentUser = User(
          id: '2',
          email: email,
          name: 'Team Member',
          teamIds: ['1'],
          isAdmin: false,
          isSuperAdmin: false,
        );
        _isLoading = false;
        notifyListeners();
        return true;
      } else if (email == 'teamadmin@example.com' && password == 'password') {
        _currentUser = User(
          id: '3',
          email: email,
          name: 'Team Admin',
          teamIds: ['3'],
          isAdmin: true,
          isSuperAdmin: false, // Normale admin, alleen eigen teams
        );
        _isLoading = false;
        notifyListeners();
        return true;
      }

      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }

  bool isAdminOfTeam(String teamId) {
    if (_currentUser == null) return false;
    if (_currentUser!.isSuperAdmin) return true; // Super admin is admin van alle teams
    return _currentUser!.isAdmin && _currentUser!.teamIds.contains(teamId);
  }

  bool isMemberOfTeam(String teamId) {
    if (_currentUser == null) return false;
    if (_currentUser!.isSuperAdmin) return true; // Super admin heeft toegang tot alle teams
    return _currentUser!.teamIds.contains(teamId);
  }

  bool canDeleteTeam(String teamId, String teamAdminId) {
    if (_currentUser == null) return false;
    // Super admin kan alle teams verwijderen, normale admin alleen eigen teams
    return _currentUser!.isSuperAdmin || _currentUser!.id == teamAdminId;
  }
}