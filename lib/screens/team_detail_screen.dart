import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/team.dart';
import '../models/event.dart';
import '../models/user.dart';

class TeamDetailScreen extends StatefulWidget {
  final String teamId;

  const TeamDetailScreen({Key? key, required this.teamId}) : super(key: key);

  @override
  _TeamDetailScreenState createState() => _TeamDetailScreenState();
}

class _TeamDetailScreenState extends State<TeamDetailScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Form controllers
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  DateTime? _selectedDateTime;
  EventType _selectedEventType = EventType.training;
  List<String> _selectedInvitedTeams = [];

  // Filtering
  EventType? _selectedFilter;
  DateTime? _dateFilter;

  // Sample events data
  List<Event> _teamEvents = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);

    final teamsProvider = Provider.of<TeamsProvider>(context, listen: false);
    teamsProvider.loadTeams();
    _loadSampleEvents();
  }

  void _loadSampleEvents() {
    _teamEvents = [
      Event(
        id: '1',
        teamId: widget.teamId,
        title: 'Weekly Training',
        description: 'Regular team training session',
        location: 'Sports Hall A',
        dateTime: DateTime.now().add(Duration(days: 1)),
        type: EventType.training,
        createdBy: '1',
      ),
      Event(
        id: '2',
        teamId: widget.teamId,
        title: 'Match vs Team B',
        description: 'Important league match',
        location: 'Main Stadium',
        dateTime: DateTime.now().add(Duration(days: 7)),
        type: EventType.match,
        invitedTeamsStatus: {'2': false, '3': true},
        createdBy: '1',
      ),
      Event(
        id: '3',
        teamId: '2', // Event uitnodiging ontvangen
        title: 'Match vs Our Team',
        description: 'Competitive match',
        location: 'Away Stadium',
        dateTime: DateTime.now().add(Duration(days: 5)),
        type: EventType.match,
        invitedTeamsStatus: {widget.teamId: false}, // Ons team is uitgenodigd
        createdBy: '2',
      ),
    ];
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final teamsProvider = Provider.of<TeamsProvider>(context);
    final userProvider = Provider.of<UserProvider>(context);

    final team = teamsProvider.getTeamById(widget.teamId);
    final currentUser = userProvider.currentUser;

    if (team == null || currentUser == null) {
      return Scaffold(
        appBar: AppBar(title: Text('Team details')),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final isAdmin = currentUser.id == team.adminId;
    final isMember = team.memberIds.contains(currentUser.id);
    final isSuperAdmin = currentUser.isSuperAdmin; // Toegevoegd: super admin check

    // Privacy check - aangepast voor super admin toegang
    if (!isMember && !isSuperAdmin) {
      return Scaffold(
        appBar: AppBar(title: Text(team.name)),
        body: Padding(
          padding: EdgeInsets.all(16),
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(team.name, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text(team.description),
                  SizedBox(height: 16),
                  Text(
                    'Je bent geen lid van dit team. Alleen teamleden kunnen de volledige inhoud zien.',
                    style: TextStyle(color: Colors.orange[800], fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(team.name),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(icon: Icon(Icons.event), text: 'Rooster'),
            Tab(icon: Icon(Icons.people), text: 'Leden'),
            Tab(icon: Icon(Icons.qr_code), text: 'Uitnodigen'),
            Tab(icon: Icon(Icons.schedule), text: 'Persoonlijk'),
          ],
        ),
        actions: [
          // Notificaties badge
          Stack(
            children: [
              IconButton(
                icon: Icon(Icons.notifications),
                onPressed: () => _showNotifications(context),
              ),
              if (teamsProvider.notifications.isNotEmpty)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '${teamsProvider.notifications.length}',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          // Toegevoegd: admin acties voor beheerders en super admins
          if (isAdmin || isSuperAdmin) ...[
            IconButton(
              icon: Icon(Icons.add),
              tooltip: 'Nieuw event/match aanmaken',
              onPressed: () => _showCreateEventDialog(context, team),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'delete_team') {
                  _showDeleteTeamConfirm(context, teamsProvider, team);
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'delete_team',
                  child: Row(
                    children: [
                      Icon(Icons.delete, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Team verwijderen', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
          ],
          // Toegevoegd: super admin indicator
          if (isSuperAdmin && !isAdmin)
            Container(
              margin: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.red[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'SUPER ADMIN',
                style: TextStyle(
                  color: Colors.red[800],
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTeamScheduleTab(team, isAdmin || isSuperAdmin), // Super admin krijgt admin rechten
          _buildMembersTab(teamsProvider, team, isAdmin || isSuperAdmin, currentUser),
          _buildInviteTab(team, isAdmin || isSuperAdmin),
          _buildPersonalScheduleTab(userProvider),
        ],
      ),
    );
  }

  Widget _buildTeamScheduleTab(Team team, bool hasAdminRights) {
    return Column(
      children: [
        // Filter bar
        Container(
          padding: EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<EventType?>(
                  value: _selectedFilter,
                  decoration: InputDecoration(
                    labelText: 'Filter type',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: [
                    DropdownMenuItem<EventType?>(value: null, child: Text('Alle types')),
                    ...EventType.values.map((e) => DropdownMenuItem(
                      value: e,
                      child: Text(_eventTypeToString(e)),
                    )),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _selectedFilter = val;
                    });
                  },
                ),
              ),
              SizedBox(width: 8),
              Expanded(
                child: InkWell(
                  onTap: _pickDateFilter,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today, size: 16),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _dateFilter == null 
                                ? 'Alle datums' 
                                : '${_dateFilter!.day}-${_dateFilter!.month}-${_dateFilter!.year}',
                            style: TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.clear),
                onPressed: () {
                  setState(() {
                    _selectedFilter = null;
                    _dateFilter = null;
                  });
                },
              ),
            ],
          ),
        ),
        Expanded(child: _buildEventsList(team, hasAdminRights)),
      ],
    );
  }

  Widget _buildEventsList(Team team, bool hasAdminRights) {
    // Filter events
    var teamEvents = _teamEvents.where((e) => 
      e.teamId == team.id || e.invitedTeamsStatus.containsKey(team.id)
    ).toList();
    
    if (_selectedFilter != null) {
      teamEvents = teamEvents.where((e) => e.type == _selectedFilter).toList();
    }
    
    if (_dateFilter != null) {
      teamEvents = teamEvents.where((e) => 
        e.dateTime.year == _dateFilter!.year &&
        e.dateTime.month == _dateFilter!.month &&
        e.dateTime.day == _dateFilter!.day
      ).toList();
    }

    if (teamEvents.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_note, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('Geen events gevonden.', style: TextStyle(fontSize: 16)),
            if (hasAdminRights) ...[
              SizedBox(height: 16),
              ElevatedButton.icon(
                icon: Icon(Icons.add),
                label: Text('Eerste event aanmaken'),
                onPressed: () => _showCreateEventDialog(context, team),
              ),
            ],
          ],
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.all(12),
      itemCount: teamEvents.length,
      separatorBuilder: (_, __) => SizedBox(height: 12),
      itemBuilder: (context, index) {
        final event = teamEvents[index];
        final isMatch = event.type == EventType.match;
        final isInvitedToMatch = event.invitedTeamsStatus.containsKey(team.id);
        final matchStatus = isInvitedToMatch ? event.invitedTeamsStatus[team.id] : null;

        return Card(
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Column(
            children: [
              ListTile(
                contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                title: Text(
                  event.title,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(event.description, style: TextStyle(fontSize: 14)),
                      SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.location_on, size: 16, color: Colors.grey[700]),
                          SizedBox(width: 6),
                          Expanded(child: Text(event.location)),
                        ],
                      ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.calendar_today, size: 16, color: Colors.grey[700]),
                          SizedBox(width: 6),
                          Text(_formatDateTime(event.dateTime)),
                        ],
                      ),
                      if (isMatch && event.invitedTeamsStatus.isNotEmpty) ...[
                        SizedBox(height: 8),
                        Text('Status uitnodigingen:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          children: event.invitedTeamsStatus.entries.map((entry) {
                            final accepted = entry.value;
                            return Chip(
                              avatar: Icon(
                                accepted ? Icons.check_circle : Icons.hourglass_top,
                                color: accepted ? Colors.green : Colors.orange,
                                size: 16,
                              ),
                              label: Text('Team ${entry.key}', style: TextStyle(fontSize: 12)),
                              backgroundColor: accepted ? Colors.green[50] : Colors.orange[50],
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _iconForEventType(event.type),
                      color: _colorForEventType(event.type),
                      size: 28,
                    ),
                    if (isMatch && event.hasPendingInvitations)
                      Icon(Icons.pending, color: Colors.orange, size: 16),
                  ],
                ),
                onTap: () => _showEventDetails(context, event),
              ),
              // Match acceptatie knoppen
              if (isInvitedToMatch && matchStatus == false)
                Container(
                  padding: EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton.icon(
                        icon: Icon(Icons.check),
                        label: Text('Accepteren'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                        onPressed: () => _acceptMatch(event.id, team.id),
                      ),
                      ElevatedButton.icon(
                        icon: Icon(Icons.close),
                        label: Text('Afwijzen'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: () => _declineMatch(event.id, team.id),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMembersTab(teamsProvider, Team team, bool hasAdminRights, User currentUser) {
    return ListView(
      padding: EdgeInsets.all(12),
      children: [
        Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.blue,
              child: Icon(Icons.admin_panel_settings, color: Colors.white),
            ),
            title: Text('Beheerder', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('User ID: ${team.adminId} - Alle rechten'),
            trailing: Icon(Icons.verified_user, color: Colors.blue),
          ),
        ),
        SizedBox(height: 8),
        Row(
          children: [
            Text('Leden (${team.memberIds.length - 1})', style: TextStyle(fontWeight: FontWeight.bold)),
            Spacer(),
            if (hasAdminRights)
              TextButton.icon(
                icon: Icon(Icons.qr_code),
                label: Text('Uitnodigen'),
                onPressed: () => _tabController.animateTo(2),
              ),
          ],
        ),
        SizedBox(height: 8),
        ...team.memberIds.where((id) => id != team.adminId).map((memberId) {
          final isCurrentUser = currentUser.id == memberId;
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.grey[600],
                child: Icon(Icons.person, color: Colors.white),
              ),
              title: Text('User ID: $memberId'),
              subtitle: Text('Lid - Basis rechten'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasAdminRights)
                    IconButton(
                      icon: Icon(Icons.remove_circle, color: Colors.red),
                      tooltip: 'Lid verwijderen',
                      onPressed: () => _showRemoveMemberConfirm(context, teamsProvider, team, memberId),
                    ),
                  if (isCurrentUser)
                    IconButton(
                      icon: Icon(Icons.exit_to_app, color: Colors.orange),
                      tooltip: 'Team verlaten',
                      onPressed: () => _showLeaveTeamConfirm(context, teamsProvider, team, currentUser),
                    ),
                ],
              ),
            ),
          );
        }).toList(),
        // Toegevoegd: super admin indicator en extra opties
        if (currentUser.isSuperAdmin && currentUser.id != team.adminId) ...[
          SizedBox(height: 16),
          Card(
            color: Colors.red[50],
            child: ListTile(
              leading: Icon(Icons.admin_panel_settings, color: Colors.red),
              title: Text('Super Admin Toegang', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
              subtitle: Text('Je hebt admin rechten over dit team als super admin'),
              trailing: Icon(Icons.security, color: Colors.red),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildInviteTab(Team team, bool hasAdminRights) {
    if (!hasAdminRights) {
      return Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Alleen beheerders kunnen nieuwe leden uitnodigen.',
            style: TextStyle(fontSize: 16),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final inviteData = 'https://teammanager.app/invite?teamId=${team.id}&code=${team.id}ABC123';

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Card(
          elevation: 6,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.qr_code_scanner, size: 48, color: Colors.blue),
                SizedBox(height: 16),
                Text(
                  'Nieuwe leden uitnodigen',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 12),
                Text(
                  'Laat nieuwe leden deze QR-code scannen om lid te worden van het team.',
                  style: TextStyle(fontSize: 14),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 20),
                Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    border: Border.all(color: Colors.grey[400]!),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.qr_code, size: 80, color: Colors.grey[600]),
                        SizedBox(height: 8),
                        Text('QR-code placeholder', style: TextStyle(color: Colors.grey[600])),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 20),
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SelectableText(
                    inviteData,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Colors.blueGrey),
                  ),
                ),
                SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    ElevatedButton.icon(
                      icon: Icon(Icons.share),
                      label: Text('Delen'),
                      onPressed: () => _shareInvite(inviteData),
                    ),
                    ElevatedButton.icon(
                      icon: Icon(Icons.copy),
                      label: Text('Kopiëren'),
                      onPressed: () => _copyInvite(inviteData),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPersonalScheduleTab(UserProvider userProvider) {
    final currentUser = userProvider.currentUser;
    if (currentUser == null) {
      return Center(child: Text('Geen gebruiker ingelogd'));
    }

    final personalEvents = _teamEvents.where((event) => 
      currentUser.teamIds.contains(event.teamId) ||
      event.invitedTeamsStatus.containsKey(currentUser.teamIds.first)
    ).toList();

    personalEvents.sort((a, b) => a.dateTime.compareTo(b.dateTime));

    if (personalEvents.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_today, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text('Geen persoonlijke events beschikbaar.', style: TextStyle(fontSize: 16)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.all(12),
      itemCount: personalEvents.length,
      separatorBuilder: (_, __) => SizedBox(height: 12),
      itemBuilder: (context, index) {
        final event = personalEvents[index];
        final teamName = 'Team ${event.teamId}';

        return Card(
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            title: Text(
              event.title,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 4),
                Text('Team: $teamName', style: TextStyle(color: Colors.blue[700], fontWeight: FontWeight.w500)),
                SizedBox(height: 4),
                Text(event.description, style: TextStyle(fontSize: 13)),
                SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.location_on, size: 14, color: Colors.grey[600]),
                    SizedBox(width: 4),
                    Expanded(child: Text(event.location, style: TextStyle(fontSize: 12))),
                  ],
                ),
                SizedBox(height: 2),
                Row(
                  children: [
                    Icon(Icons.calendar_today, size: 14, color: Colors.grey[600]),
                    SizedBox(width: 4),
                    Text(_formatDateTime(event.dateTime), style: TextStyle(fontSize: 12)),
                  ],
                ),
              ],
            ),
            trailing: Icon(
              _iconForEventType(event.type),
              color: _colorForEventType(event.type),
              size: 24,
            ),
            onTap: () => _showEventDetails(context, event),
          ),
        );
      },
    );
  }

  Future<void> _pickDateFilter() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _dateFilter ?? DateTime.now(),
      firstDate: DateTime.now().subtract(Duration(days: 365)),
      lastDate: DateTime.now().add(Duration(days: 365)),
    );
    
    if (date != null) {
      setState(() {
        _dateFilter = date;
      });
    }
  }

  void _acceptMatch(String eventId, String teamId) {
    setState(() {
      final eventIndex = _teamEvents.indexWhere((e) => e.id == eventId);
      if (eventIndex != -1) {
        final event = _teamEvents[eventIndex];
        final newStatus = Map<String, bool>.from(event.invitedTeamsStatus);
        newStatus[teamId] = true;
        _teamEvents[eventIndex] = event.copyWith(invitedTeamsStatus: newStatus);
      }
    });
    
    // Toegevoegd: notificatie via provider
    final teamsProvider = Provider.of<TeamsProvider>(context, listen: false);
    teamsProvider.addNotification('Match uitnodiging geaccepteerd');
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Match uitnodiging geaccepteerd')),
    );
  }

  void _declineMatch(String eventId, String teamId) {
    setState(() {
      final eventIndex = _teamEvents.indexWhere((e) => e.id == eventId);
      if (eventIndex != -1) {
        final event = _teamEvents[eventIndex];
        final newStatus = Map<String, bool>.from(event.invitedTeamsStatus);
        newStatus.remove(teamId);
        _teamEvents[eventIndex] = event.copyWith(invitedTeamsStatus: newStatus);
      }
    });
    
    // Toegevoegd: notificatie via provider
    final teamsProvider = Provider.of<TeamsProvider>(context, listen: false);
    teamsProvider.addNotification('Match uitnodiging afgewezen');
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Match uitnodiging afgewezen')),
    );
  }

  // Toegevoegd: team verwijderen functionaliteit
  void _showDeleteTeamConfirm(BuildContext context, teamsProvider, Team team) {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final currentUser = userProvider.currentUser!;
    final isTeamAdmin = currentUser.id == team.adminId;
    final isSuperAdmin = currentUser.isSuperAdmin;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Team verwijderen'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Weet je zeker dat je het team "${team.name}" wilt verwijderen?'),
            SizedBox(height: 12),
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                border: Border.all(color: Colors.red[200]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.warning, color: Colors.red, size: 20),
                      SizedBox(width: 8),
                      Text('Waarschuwing', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                    ],
                  ),
                  SizedBox(height: 8),
                  Text('• Alle events en matches worden verwijderd'),
                  Text('• Alle leden verliezen toegang tot het team'),
                  Text('• Deze actie kan niet ongedaan worden gemaakt'),
                  if (!isTeamAdmin && isSuperAdmin) ...[
                    SizedBox(height: 8),
                    Text(
                      '• Je verwijdert een team van een andere beheerder (super admin rechten)',
                      style: TextStyle(color: Colors.red[800], fontWeight: FontWeight.bold),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.info, color: Colors.blue, size: 16),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Team: ${team.name}\nBeheerder: User ${team.adminId}\nLeden: ${team.memberIds.length}',
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('Annuleren')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              final success = teamsProvider.deleteTeam(team.id, currentUser.id);
              Navigator.of(ctx).pop();
              
              if (success) {
                Navigator.of(context).pop(); // Terug naar teams overzicht
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Team "${team.name}" succesvol verwijderd'),
                    backgroundColor: Colors.red,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Fout: Kon team niet verwijderen'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: Text('Definitief verwijderen'),
          ),
        ],
      ),
    );
  }

  // Toegevoegd: notificaties systeem
  void _showNotifications(BuildContext context) {
    final teamsProvider = Provider.of<TeamsProvider>(context, listen: false);
    final notifications = teamsProvider.notifications;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.notifications, color: Colors.blue),
            SizedBox(width: 8),
            Text('Notificaties'),
          ],
        ),
        content: Container(
          width: double.maxFinite,
          child: notifications.isEmpty
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.notifications_off, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text('Geen nieuwe notificaties'),
                  ],
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    return Card(
                      margin: EdgeInsets.symmetric(vertical: 2),
                      child: ListTile(
                        leading: Icon(Icons.notification_important, color: Colors.blue),
                        title: Text(notifications[index]),
                        dense: true,
                        trailing: Icon(Icons.fiber_new, color: Colors.red),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          if (notifications.isNotEmpty)
            TextButton(
              onPressed: () {
                teamsProvider.clearNotifications();
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Alle notificaties gewist')),
                );
              },
              child: Text('Alles wissen'),
            ),
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('Sluiten')),
        ],
      ),
    );
  }

  void _showCreateEventDialog(BuildContext context, Team team) {
    final teamsProvider = Provider.of<TeamsProvider>(context, listen: false);
    _titleController.clear();
    _descriptionController.clear();
    _locationController.clear();
    _selectedDateTime = null;
    _selectedEventType = EventType.training;
    _selectedInvitedTeams.clear();

    showDialog(
      context: context,
      builder: (ctx) {
        final availableTeams = teamsProvider.teams.where((t) => t.id != team.id).toList();

        return StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: Text('Nieuw event/match aanmaken'),
            content: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Titel *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => value == null || value.isEmpty ? 'Vul een titel in' : null,
                    ),
                    SizedBox(height: 12),
                    TextFormField(
                      controller: _descriptionController,
                      decoration: InputDecoration(
                        labelText: 'Beschrijving *',
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 2,
                      validator: (value) => value == null || value.isEmpty ? 'Vul een beschrijving in' : null,
                    ),
                    SizedBox(height: 12),
                    TextFormField(
                      controller: _locationController,
                      decoration: InputDecoration(
                        labelText: 'Locatie *',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => value == null || value.isEmpty ? 'Vul een locatie in' : null,
                    ),
                    SizedBox(height: 16),
                    InkWell(
                      onTap: () => _pickDateTime(setState),
                      child: Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _selectedDateTime == null
                                                                        ? 'Kies datum en tijd *'
                                    : _formatDateTime(_selectedDateTime!),
                                style: TextStyle(
                                  color: _selectedDateTime == null ? Colors.grey[600] : Colors.black,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 16),
                    DropdownButtonFormField<EventType>(
                      value: _selectedEventType,
                      decoration: InputDecoration(
                        labelText: 'Type *',
                        border: OutlineInputBorder(),
                      ),
                      items: EventType.values
                          .map((e) => DropdownMenuItem(
                                value: e,
                                child: Text(_eventTypeToString(e)),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedEventType = val;
                            if (_selectedEventType != EventType.match) {
                              _selectedInvitedTeams.clear();
                            }
                          });
                        }
                      },
                    ),
                    if (_selectedEventType == EventType.match && availableTeams.isNotEmpty) ...[
                      SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text('Teams uitnodigen voor match:', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      SizedBox(height: 8),
                      Container(
                        height: 120,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: ListView(
                          children: availableTeams.map((t) {
                            final isSelected = _selectedInvitedTeams.contains(t.id);
                            return CheckboxListTile(
                              title: Text(t.name),
                              subtitle: Text(t.description),
                              value: isSelected,
                              onChanged: (val) {
                                setState(() {
                                  if (val == true) {
                                    _selectedInvitedTeams.add(t.id);
                                  } else {
                                    _selectedInvitedTeams.remove(t.id);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('Annuleren')),
              ElevatedButton(
                onPressed: () => _saveEvent(ctx, team),
                child: Text('Opslaan'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _saveEvent(BuildContext ctx, Team team) {
    if (_formKey.currentState?.validate() != true) return;
    if (_selectedDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kies een datum en tijd')),
      );
      return;
    }

    final invitedStatus = <String, bool>{};
    for (var teamId in _selectedInvitedTeams) {
      invitedStatus[teamId] = false; // Nog niet geaccepteerd
    }

    final newEvent = Event(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      teamId: team.id,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      location: _locationController.text.trim(),
      dateTime: _selectedDateTime!,
      type: _selectedEventType,
      invitedTeamsStatus: invitedStatus,
      createdBy: Provider.of<UserProvider>(context, listen: false).currentUser!.id,
    );

    setState(() {
      _teamEvents.add(newEvent);
    });

    // Toegevoegd: notificatie bij event aanmaken
    final teamsProvider = Provider.of<TeamsProvider>(context, listen: false);
    teamsProvider.addNotification('${_selectedEventType == EventType.match ? "Match" : "Event"} "${newEvent.title}" aangemaakt');

    Navigator.of(ctx).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${_selectedEventType == EventType.match ? "Match" : "Event"} aangemaakt')),
    );
  }

  Future<void> _pickDateTime(StateSetter setState) async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(Duration(days: 365)),
    );
    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: 18, minute: 0),
    );
    if (time == null) return;

    setState(() {
      _selectedDateTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  void _shareInvite(String inviteData) {
    final teamsProvider = Provider.of<TeamsProvider>(context, listen: false);
    teamsProvider.addNotification('Uitnodiging gedeeld');
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Uitnodiging gedeeld (placeholder functionaliteit)')),
    );
  }

  void _copyInvite(String inviteData) {
    final teamsProvider = Provider.of<TeamsProvider>(context, listen: false);
    teamsProvider.addNotification('Uitnodigingslink gekopieerd');
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Uitnodigingslink gekopieerd naar klembord')),
    );
  }

  void _showRemoveMemberConfirm(BuildContext context, teamsProvider, Team team, String userId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Lid verwijderen'),
        content: Text('Weet je zeker dat je dit lid wilt verwijderen uit het team?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('Annuleren')),
          TextButton(
            onPressed: () {
              teamsProvider.removeMember(team.id, userId);
              Navigator.of(ctx).pop();
            },
            child: Text('Verwijderen', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showLeaveTeamConfirm(BuildContext context, teamsProvider, Team team, User currentUser) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Team verlaten'),
        content: Text('Weet je zeker dat je het team wilt verlaten? Deze actie kan niet ongedaan worden gemaakt.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('Annuleren')),
          TextButton(
            onPressed: () {
              teamsProvider.leaveTeam(team.id, currentUser.id);
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: Text('Verlaten', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showEventDetails(BuildContext context, Event event) {
    final userProvider = Provider.of<UserProvider>(context, listen: false);
    final currentUser = userProvider.currentUser!;
    final isInvitedToMatch = event.invitedTeamsStatus.containsKey(currentUser.teamIds.first);
    final matchStatus = isInvitedToMatch ? event.invitedTeamsStatus[currentUser.teamIds.first] : null;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(event.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(event.description),
              SizedBox(height: 16),
              _buildEventDetailRow(Icons.location_on, 'Locatie', event.location),
              SizedBox(height: 8),
              _buildEventDetailRow(Icons.calendar_today, 'Datum & tijd', _formatDateTime(event.dateTime)),
              SizedBox(height: 8),
              _buildEventDetailRow(Icons.category, 'Type', _eventTypeToString(event.type)),
              _buildEventDetailRow(Icons.person, 'Aangemaakt door', 'User ${event.createdBy}'),
              if (event.type == EventType.match && event.invitedTeamsStatus.isNotEmpty) ...[
                SizedBox(height: 16),
                Text('Uitgenodigde teams:', style: TextStyle(fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                ...event.invitedTeamsStatus.entries.map((entry) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                  child: Row(
                    children: [
                      Icon(
                        entry.value ? Icons.check_circle : Icons.hourglass_top,
                        color: entry.value ? Colors.green : Colors.orange,
                        size: 16,
                      ),
                      SizedBox(width: 8),
                      Text('Team ${entry.key}'),
                      Spacer(),
                      Text(
                        entry.value ? 'Geaccepteerd' : 'Wachtend',
                        style: TextStyle(
                          color: entry.value ? Colors.green : Colors.orange,
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                )),
              ],
              if (isInvitedToMatch && matchStatus == false) ...[
                SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    border: Border.all(color: Colors.blue[200]!),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Je team is uitgenodigd voor deze match',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue[800]),
                      ),
                      SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          ElevatedButton.icon(
                            icon: Icon(Icons.check),
                            label: Text('Accepteren'),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                            onPressed: () {
                              _acceptMatch(event.id, currentUser.teamIds.first);
                              Navigator.of(ctx).pop();
                            },
                          ),
                          ElevatedButton.icon(
                            icon: Icon(Icons.close),
                            label: Text('Afwijzen'),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                            onPressed: () {
                              _declineMatch(event.id, currentUser.teamIds.first);
                              Navigator.of(ctx).pop();
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('Sluiten')),
          TextButton(
            onPressed: () {
              _openRoutePlanner(event.location);
              Navigator.of(ctx).pop();
            },
            child: Text('Route plannen'),
          ),
        ],
      ),
    );
  }

  Widget _buildEventDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey[700]),
          SizedBox(width: 8),
          Text('$label: ', style: TextStyle(fontWeight: FontWeight.w500)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Future<void> _openRoutePlanner(String location) async {
    final query = Uri.encodeComponent(location);
    final googleMapsUrl = Uri.parse('https://www.google.com/maps/dir/?api=1&destination=$query');

    try {
      if (await canLaunchUrl(googleMapsUrl)) {
        await launchUrl(googleMapsUrl);
        
        // Toegevoegd: notificatie bij routeplanner gebruik
        final teamsProvider = Provider.of<TeamsProvider>(context, listen: false);
        teamsProvider.addNotification('Routeplanner geopend naar: $location');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Kan Google Maps niet openen')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Fout bij openen routeplanner')),
      );
    }
  }

  IconData _iconForEventType(EventType type) {
    switch (type) {
      case EventType.training:
        return Icons.fitness_center;
      case EventType.meeting:
        return Icons.meeting_room;
      case EventType.match:
        return Icons.sports_soccer;
      case EventType.other:
      default:
        return Icons.event;
    }
  }

  Color _colorForEventType(EventType type) {
    switch (type) {
      case EventType.training:
        return Colors.blue;
      case EventType.meeting:
        return Colors.purple;
      case EventType.match:
        return Colors.green;
      case EventType.other:
      default:
        return Colors.grey;
    }
  }

  String _formatDateTime(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _eventTypeToString(EventType type) {
    switch (type) {
      case EventType.training:
        return 'Training';
      case EventType.meeting:
        return 'Vergadering';
      case EventType.match:
        return 'Wedstrijd';
      case EventType.other:
      default:
        return 'Overig';
    }
  }
}