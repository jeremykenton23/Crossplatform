import 'package:flutter/material.dart';
import '../models/event.dart';

class EventsProvider with ChangeNotifier {
  List<Event> _events = [];
  bool _isLoading = false;

  List<Event> get events => _events;
  bool get isLoading => _isLoading;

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
        ),
        Event(
          id: '2',
          teamId: teamId,
          title: 'Match vs Competitors',
          description: 'Important league match',
          location: 'Main Stadium',
          dateTime: DateTime.now().add(Duration(days: 7)),
          type: EventType.match,
          invitedTeamsStatus: {'2': false}, // team '2' nog niet geaccepteerd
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
      );

      _events.add(newEvent);
      notifyListeners();
      return true;
    } catch (e) {
      return false;
    }
  }

  List<Event> getEventsForTeam(String teamId) {
    return _events.where((event) => event.teamId == teamId).toList();
  }

  List<Event> getPersonalSchedule(List<String> userTeamIds) {
    final events = _events.where((event) => userTeamIds.contains(event.teamId)).toList();

    final uniqueEvents = <String, Event>{};
    for (var event in events) {
      uniqueEvents[event.id] = event;
    }
    return uniqueEvents.values.toList();
  }

  // Update acceptatie status van een uitgenodigd team
  void acceptMatch(String eventId, String teamId) {
    final index = _events.indexWhere((e) => e.id == eventId);
    if (index == -1) return;

    final event = _events[index];
    if (event.invitedTeamsStatus.containsKey(teamId)) {
      final newStatus = Map<String, bool>.from(event.invitedTeamsStatus);
      newStatus[teamId] = true;
      _events[index] = event.copyWith(invitedTeamsStatus: newStatus);
      notifyListeners();
    }
  }
}