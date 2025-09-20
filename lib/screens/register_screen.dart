import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user.dart';

class RegisterScreen extends StatefulWidget {
  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  String _name = '';
  String _email = '';
  String _password = '';
  bool _isLoading = false;
  String? _errorMessage;

  void _submit() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    _formKey.currentState?.save();

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // TODO: Vervang dit met echte registratie via backend
      await Future.delayed(Duration(seconds: 2));

      // Dummy registratie: accepteer elke email behalve als die al 'admin@example.com' is
      if (_email == 'admin@example.com' || _email == 'user@example.com') {
        setState(() {
          _errorMessage = 'Dit e-mailadres is al in gebruik.';
          _isLoading = false;
        });
        return;
      }

      // Maak nieuwe user aan (dummy)
      final newUser  = User(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        email: _email,
        name: _name,
        teamIds: [],
        isAdmin: false,
      );

      // Login direct na registratie
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      userProvider.login(newUser .email, _password); // Voor dummy login

      // Navigeer naar teams scherm
      Navigator.pushReplacementNamed(context, '/teams');
    } catch (e) {
      setState(() {
        _errorMessage = 'Er is een fout opgetreden. Probeer het opnieuw.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Registreren'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Card(
            elevation: 6,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Maak een account aan',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 24),
                    TextFormField(
                      decoration: InputDecoration(labelText: 'Naam'),
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.trim().length < 3) {
                          return 'Vul een geldige naam in (minimaal 3 tekens)';
                        }
                        return null;
                      },
                      onSaved: (value) => _name = value!.trim(),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      decoration: InputDecoration(labelText: 'E-mail'),
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || !value.contains('@')) {
                          return 'Vul een geldig e-mailadres in';
                        }
                        return null;
                      },
                      onSaved: (value) => _email = value!.trim(),
                    ),
                    SizedBox(height: 16),
                    TextFormField(
                      decoration: InputDecoration(labelText: 'Wachtwoord'),
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      validator: (value) {
                        if (value == null || value.length < 6) {
                          return 'Wachtwoord moet minimaal 6 tekens bevatten';
                        }
                        return null;
                      },
                      onSaved: (value) => _password = value!,
                      onFieldSubmitted: (_) => _submit(),
                    ),
                    SizedBox(height: 24),
                    if (_errorMessage != null)
                      Text(
                        _errorMessage!,
                        style: TextStyle(color: Colors.red),
                      ),
                    if (_isLoading)
                      CircularProgressIndicator()
                    else
                      ElevatedButton(
                        onPressed: _submit,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                          child: Text('Registreren', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                    SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        Navigator.pushReplacementNamed(context, '/login');
                      },
                      child: Text('Heb je al een account? Log in'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}