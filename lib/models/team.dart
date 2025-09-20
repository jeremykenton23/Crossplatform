import 'package:flutter/material.dart';

class Team {
  final String id;
  final String name;
  final String description;
  final String adminId;
  final List<String> memberIds;
  final bool isPrivate;
  final DateTime createdAt;

  Team({
    required this.id,
    required this.name,
    required this.description,
    required this.adminId,
    required this.memberIds,
    required this.isPrivate,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory Team.fromJson(Map<String, dynamic> json) {
    return Team(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      adminId: json['adminId'],
      memberIds: List<String>.from(json['memberIds']),
      isPrivate: json['isPrivate'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

class TeamsProvider with ChangeNotifier {
  List<Team> _teams = [];
  bool _isLoading = false;
  List<String> _notifications = [];

  List<Team> get teams => _teams;
  bool get isLoading => _isLoading;
  List<String> get notifications => _notifications;

  void addNotification(String message) {
    _notifications.add(message);
    notifyListeners();
  }

  void clearNotifications() {
    _notifications.clear();
    notifyListeners();
  }

  Future<void> loadTeams() async {
    _isLoading = true;
    notifyListeners();

    try {
      await Future.delayed(Duration(seconds: 1));

      _teams = [
        Team(
          id: '1',
          name: 'Development Team',
          description: 'Software development team',
          adminId: '1',
          memberIds: ['1', '2'],
          isPrivate: true,
        ),
        Team(
          id: '2',
          name: 'Marketing Team',
          description: 'Marketing and promotions',
          adminId: '1',
          memberIds: ['1'],
          isPrivate: false,
        ),
        Team(
          id: '3',
          name: 'Design Team',
          description: 'UI/UX design team',
          adminId: '3',
          memberIds: ['3', '4'],
          isPrivate: true,
        ),
        Team(
          id: '4',
          name: 'Sales Team',
          description: 'Sales and customer relations',
          adminId: '4',
          memberIds: ['4', '5'],
          isPrivate: false,
        ),
        Team(
          id: '5',
          name: 'QA Team',
          description: 'Quality assurance team',
          adminId: '5',
          memberIds: ['5', '6'],
          isPrivate: true,
        ),
      ];

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createTeam(String name, String description, String adminId) async {
    try {
      await Future.delayed(Duration(seconds: 1));

      final newTeam = Team(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        description: description,
        adminId: adminId,
        memberIds: [adminId],
        isPrivate: true,
      );

      _teams.add(newTeam);
      addNotification('Team "$name" aangemaakt');
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  void removeMember(String teamId, String userId) {
    final teamIndex = _teams.indexWhere((t) => t.id == teamId);
    if (teamIndex != -1) {
      final team = _teams[teamIndex];
      if (team.memberIds.contains(userId)) {
        team.memberIds.remove(userId);
        addNotification('Lid verwijderd uit "${team.name}"');
        notifyListeners();
      }
    }
  }

  void leaveTeam(String teamId, String userId) {
    removeMember(teamId, userId);
    final team = getTeamById(teamId);
    if (team != null) {
      addNotification('Je hebt "${team.name}" verlaten');
    }
  }

  bool deleteTeam(String teamId, String requestingUserId) {
    final team = getTeamById(teamId);
    if (team == null) return false;

    // Check permissions (moet in echte app via backend)
    // Hier simuleren we dat user ID '1' super admin is
    final isSuperAdmin = requestingUserId == '1';
    final isTeamAdmin = team.adminId == requestingUserId;
    
    if (!isSuperAdmin && !isTeamAdmin) {
      return false; // Geen rechten om te verwijderen
    }

    _teams.removeWhere((t) => t.id == teamId);
    addNotification('Team "${team.name}" verwijderd${!isTeamAdmin ? ' (door super admin)' : ''}');
    notifyListeners();
    return true;
  }

  Team? getTeamById(String id) {
    try {
      return _teams.firstWhere((team) => team.id == id);
    } catch (e) {
      return null;
    }
  }

  List<Team> getAllTeams() {
    return List.from(_teams);
  }

  List<Team> getTeamsForUser(String userId, {bool includeAll = false}) {
    if (includeAll) {
      return getAllTeams();
    }
    return _teams.where((team) => team.memberIds.contains(userId)).toList();
  }
}