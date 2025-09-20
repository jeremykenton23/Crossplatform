import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/login_screen.dart';
import 'screens/teams_screen.dart';
import 'screens/team_detail_screen.dart';
import 'screens/events_screen.dart';
import 'screens/personal_schedule_screen.dart';
import 'screens/register_screen.dart';

import 'models/team.dart';
import 'models/user.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => UserProvider()),
        ChangeNotifierProvider(create: (context) => TeamsProvider()),
      ],
      child: MaterialApp(
        title: 'TeamManager',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          visualDensity: VisualDensity.adaptivePlatformDensity,
        ),
        initialRoute: '/login',
        routes: {
          '/login': (context) => LoginScreen(),
          '/register': (context) => RegisterScreen(),
          '/teams': (context) => TeamsScreen(),
          '/team_detail': (context) {
            final teamId = ModalRoute.of(context)!.settings.arguments as String;
            return TeamDetailScreen(teamId: teamId);
          },
          '/events': (context) => EventsScreen(),
          '/personal_schedule': (context) => PersonalScheduleScreen(),
        },
      ),
    );
  }
}