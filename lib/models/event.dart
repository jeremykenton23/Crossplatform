import 'package:flutter/material.dart';

enum EventType {
  training,
  meeting,
  match,
  other,
}

class Event {
  final String id;
  final String teamId;
  final String title;
  final String description;
  final String location;
  final DateTime dateTime;
  final EventType type;
  final Map<String, bool> invitedTeamsStatus; // teamId -> accepted status
  final String createdBy;

  Event({
    required this.id,
    required this.teamId,
    required this.title,
    required this.description,
    required this.location,
    required this.dateTime,
    required this.type,
    Map<String, bool>? invitedTeamsStatus,
    required this.createdBy,
  }) : invitedTeamsStatus = invitedTeamsStatus ?? {};

  List<String> get invitedTeamIds => invitedTeamsStatus.keys.toList();
  bool get isAccepted => invitedTeamsStatus.values.every((accepted) => accepted);
  bool get hasPendingInvitations => invitedTeamsStatus.values.contains(false);

  factory Event.fromJson(Map<String, dynamic> json) {
    return Event(
      id: json['id'],
      teamId: json['teamId'],
      title: json['title'],
      description: json['description'],
      location: json['location'],
      dateTime: DateTime.parse(json['dateTime']),
      type: EventType.values.firstWhere((e) => e.toString() == 'EventType.${json['type']}'),
      invitedTeamsStatus: Map<String, bool>.from(json['invitedTeamsStatus'] ?? {}),
      createdBy: json['createdBy'],
    );
  }

  Event copyWith({
    String? id,
    String? teamId,
    String? title,
    String? description,
    String? location,
    DateTime? dateTime,
    EventType? type,
    Map<String, bool>? invitedTeamsStatus,
    String? createdBy,
  }) {
    return Event(
      id: id ?? this.id,
      teamId: teamId ?? this.teamId,
      title: title ?? this.title,
      description: description ?? this.description,
      location: location ?? this.location,
      dateTime: dateTime ?? this.dateTime,
      type: type ?? this.type,
      invitedTeamsStatus: invitedTeamsStatus ?? this.invitedTeamsStatus,
      createdBy: createdBy ?? this.createdBy,
    );
  }
}

class EventsProvider with ChangeNotifier {
  List<Event> _events = [];
  bool _isLoading = false;
  List<String> _notifications = [];

  List<Event> get events => _events;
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

  Future<void> loadEvents(String teamId) async {
    _isLoading = true;
    notifyListeners();

    try {
      await Future.delayed(Duration(seconds: 1));

      _events = [
        Event(
          id: '1',
          teamId: teamId,
          title: 'Weekly Training',
          description: 'Regular team training session',
          location: 'Sports Hall A',
          dateTime: DateTime.now().add(Duration(days: 1)),
          type: EventType.training,
          createdBy: '1',
        ),
        Event(
          id: '2',
          teamId: teamId,
          title: 'Match vs Competitors',
          description: 'Important league match',
          location: 'Main Stadium',
          dateTime: DateTime.now().add(Duration(days: 7)),
          type: EventType.match,
          invitedTeamsStatus: {'2': false, '3': true},
          createdBy: '1',
        ),
      ];

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createEvent({
    required String teamId,
    required String title,
    required String description,
    required String location,
    required DateTime dateTime,
    required EventType type,
    Map<String, bool> invitedTeamsStatus = const {},
    required String createdBy,
  }) async {
    try {
      await Future.delayed(Duration(seconds: 1));

      final newEvent = Event(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        teamId: teamId,
        title: title,
        description: description,
        location: location,
        dateTime: dateTime,
        type: type,
        invitedTeamsStatus: invitedTeamsStatus,
        createdBy: createdBy,
      );

      _events.add(newEvent);
      
      // Notificatie voor uitgenodigde teams
      if (type == EventType.match && invitedTeamsStatus.isNotEmpty) {
        addNotification('Nieuwe match uitnodiging: $title');
      }
      
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  void acceptMatch(String eventId, String teamId) {
    final index = _events.indexWhere((e) => e.id == eventId);
    if (index == -1) return;

    final event = _events[index];
    final newStatus = Map<String, bool>.from(event.invitedTeamsStatus);
    newStatus[teamId] = true;
    
    _events[index] = event.copyWith(invitedTeamsStatus: newStatus);
    addNotification('Match geaccepteerd: ${event.title}');
    notifyListeners();
  }

  void declineMatch(String eventId, String teamId) {
    final index = _events.indexWhere((e) => e.id == eventId);
    if (index == -1) return;

    final event = _events[index];
    final newStatus = Map<String, bool>.from(event.invitedTeamsStatus);
    newStatus.remove(teamId);
    
    _events[index] = event.copyWith(invitedTeamsStatus: newStatus);
    addNotification('Match afgewezen: ${event.title}');
    notifyListeners();
  }

  List<Event> getEventsForTeam(String teamId) {
    return _events.where((event) => event.teamId == teamId || event.invitedTeamsStatus.containsKey(teamId)).toList();
  }

  List<Event> getPersonalSchedule(List<String> userTeamIds) {
    final events = _events.where((event) => 
      userTeamIds.contains(event.teamId) || 
      event.invitedTeamsStatus.keys.any((teamId) => userTeamIds.contains(teamId))
    ).toList();

    final uniqueEvents = <String, Event>{};
    for (var event in events) {
      uniqueEvents[event.id] = event;
    }
    return uniqueEvents.values.toList();
  }

  List<Event> getFilteredEvents(String teamId, {EventType? typeFilter, DateTime? dateFilter}) {
    var events = getEventsForTeam(teamId);
    
    if (typeFilter != null) {
      events = events.where((e) => e.type == typeFilter).toList();
    }
    
    if (dateFilter != null) {
      events = events.where((e) => 
        e.dateTime.year == dateFilter.year &&
        e.dateTime.month == dateFilter.month &&
        e.dateTime.day == dateFilter.day
      ).toList();
    }
    
    return events;
  }
}