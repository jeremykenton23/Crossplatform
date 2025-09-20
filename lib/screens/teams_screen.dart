import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/team.dart';
import '../models/user.dart';

class TeamsScreen extends StatefulWidget {
  @override
  _TeamsScreenState createState() => _TeamsScreenState();
}

class _TeamsScreenState extends State<TeamsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<TeamsProvider>(context, listen: false).loadTeams();
    });
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final teamsProvider = Provider.of<TeamsProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('My Teams'),
        actions: [
          // Notificaties badge
          Stack(
            children: [
              IconButton(
                icon: Icon(Icons.notifications),
                onPressed: () => _showNotifications(context, teamsProvider),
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
          IconButton(
            icon: Icon(Icons.schedule),
            onPressed: () {
              Navigator.pushNamed(context, '/personal_schedule');
            },
          ),
          IconButton(
            icon: Icon(Icons.logout),
            onPressed: () {
              userProvider.logout();
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateTeamDialog(context),
        child: Icon(Icons.add),
        tooltip: 'Nieuw team aanmaken',
      ),
      body: teamsProvider.isLoading
          ? Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: teamsProvider.teams.length,
              itemBuilder: (context, index) {
                final team = teamsProvider.teams[index];
                final isAdmin = userProvider.currentUser?.id == team.adminId;
                final isMember = team.memberIds.contains(userProvider.currentUser?.id);

                return Card(
                  margin: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: ListTile(
                    title: Text(team.name),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(team.description),
                        SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(
                              team.isPrivate ? Icons.lock : Icons.public,
                              size: 16,
                              color: team.isPrivate ? Colors.orange : Colors.green,
                            ),
                            SizedBox(width: 4),
                            Text(
                              team.isPrivate ? 'Privé' : 'Openbaar',
                              style: TextStyle(fontSize: 12),
                            ),
                            SizedBox(width: 12),
                            if (isAdmin)
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.blue[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text('Admin', style: TextStyle(fontSize: 10, color: Colors.blue[800])),
                              )
                            else if (isMember)
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.green[100],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text('Lid', style: TextStyle(fontSize: 10, color: Colors.green[800])),
                              ),
                          ],
                        ),
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.arrow_forward_ios),
                          onPressed: () {
                            Navigator.pushNamed(
                              context,
                              '/team_detail',
                              arguments: team.id,
                            );
                          },
                        ),
                      ],
                    ),
                    onTap: () {
                      Navigator.pushNamed(
                        context,
                        '/team_detail',
                        arguments: team.id,
                      );
                    },
                  ),
                );
              },
            ),
    );
  }

  void _showNotifications(BuildContext context, TeamsProvider teamsProvider) {
    final notifications = teamsProvider.notifications;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Notificaties'),
        content: Container(
          width: double.maxFinite,
          child: notifications.isEmpty
              ? Text('Geen nieuwe notificaties')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: notifications.length,
                  itemBuilder: (context, index) {
                    return ListTile(
                      leading: Icon(Icons.notification_important, color: Colors.blue),
                      title: Text(notifications[index]),
                      dense: true,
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
              },
              child: Text('Wissen'),
            ),
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: Text('Sluiten')),
        ],
      ),
    );
  }

  void _showCreateTeamDialog(BuildContext context) {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final teamsProvider = Provider.of<TeamsProvider>(context, listen: false);
    final userProvider = Provider.of<UserProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Nieuw team aanmaken'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'Team naam',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 12),
            TextField(
              controller: descriptionController,
              decoration: InputDecoration(
                labelText: 'Beschrijving',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuleren'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isNotEmpty) {
                final success = await teamsProvider.createTeam(
                  nameController.text,
                  descriptionController.text,
                  userProvider.currentUser!.id,
                );
                Navigator.pop(context);
                if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Team aangemaakt - je bent automatisch beheerder')),
                  );
                }
              }
            },
            child: Text('Aanmaken'),
          ),
        ],
      ),
    );
  }
}