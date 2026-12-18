
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

const adminEmail = 'mdsagormiah649@gmail.com';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const AS444App());
}

class AS444App extends StatelessWidget {
  const AS444App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AS444 Bajje',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
        ),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingPage();
        }
        if (snapshot.data == null) return const LoginPage();
        return const HomePage();
      },
    );
  }
}

class LoadingPage extends StatelessWidget {
  const LoadingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;

  Future<void> login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      message('Email ও Password লিখুন');
      return;
    }

    setState(() => loading = true);
    try {
      final result = await FirebaseAuth.instance
          .signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );

      final user = result.user!;
      await user.reload();

      if (!user.emailVerified) {
        await user.sendEmailVerification();
        await FirebaseAuth.instance.signOut();
        message('আপনার Email যাচাই করুন। Verification link পাঠানো হয়েছে।');
      }
    } on FirebaseAuthException catch (e) {
      message(e.message ?? 'Login করা যায়নি');
    } catch (e) {
      message('সমস্যা হয়েছে: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> register() async {
    if (email.text.trim().isEmpty || password.text.length < 6) {
      message('সঠিক Email এবং কমপক্ষে ৬ অক্ষরের Password দিন');
      return;
    }

    setState(() => loading = true);
    try {
      final result = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(result.user!.uid)
          .set({
        'email': email.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      await result.user!.sendEmailVerification();
      await FirebaseAuth.instance.signOut();

      message('Account তৈরি হয়েছে। Email যাচাই করে Login করুন।');
    } on FirebaseAuthException catch (e) {
      message(e.message ?? 'Registration হয়নি');
    } catch (e) {
      message('সমস্যা হয়েছে: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void message(String text) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(Icons.sports_esports,
                  size: 75, color: Colors.deepPurple),
              const SizedBox(height: 12),
              const Text('AS444 Bajje',
                  style: TextStyle(
                      fontSize: 30, fontWeight: FontWeight.bold)),
              const SizedBox(height: 30),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: loading ? null : login,
                  child: Text(loading ? 'অপেক্ষা করুন...' : 'Login'),
                ),
              ),
              TextButton(
                onPressed: loading ? null : register,
                child: const Text('Create New Account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    final isAdmin =
        user.email?.toLowerCase() == adminEmail.toLowerCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('AS444 Bajje'),
        actions: [
          IconButton(
            onPressed: () => FirebaseAuth.instance.signOut(),
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.person),
              ),
              title: const Text('Welcome'),
              subtitle: Text(user.email ?? ''),
            ),
          ),
          if (isAdmin)
            Card(
              child: ListTile(
                leading: const Icon(Icons.admin_panel_settings),
                title: const Text('Admin Panel'),
                subtitle: const Text('Manage Games'),
                trailing: const Icon(Icons.arrow_forward),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AdminPage(),
                    ),
                  );
                },
              ),
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('Available Games',
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold)),
          ),
          const GameList(),
        ],
      ),
    );
  }
}

class GameList extends StatelessWidget {
  const GameList({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('games')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('Game list লোড করা যায়নি');
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final games = snapshot.data!.docs;
        if (games.isEmpty) {
          return const Text('এখনো কোনো Game যোগ করা হয়নি');
        }

        return Column(
          children: games.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return Card(
              child: ListTile(
                leading: const Icon(Icons.sports_esports),
                title: Text(data['name']?.toString() ?? 'Game'),
                subtitle: Text(
                  data['description']?.toString() ?? '',
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  final name = TextEditingController();
  final description = TextEditingController();
  bool loading = false;

  Future<void> addGame() async {
    if (name.text.trim().isEmpty) return;

    setState(() => loading = true);
    try {
      final user = FirebaseAuth.instance.currentUser!;
      final adminDoc = await FirebaseFirestore.instance
          .collection('admins')
          .doc(user.uid)
          .get();

      if (!adminDoc.exists || adminDoc.data()?['enabled'] != true) {
        throw Exception('Admin অনুমতি পাওয়া যায়নি');
      }

      await FirebaseFirestore.instance.collection('games').add({
        'name': name.text.trim(),
        'description': description.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      name.clear();
      description.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Game যোগ হয়েছে')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('সমস্যা: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Panel')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(
                labelText: 'Game Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: description,
              decoration: const InputDecoration(
                labelText: 'Game Description',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: loading ? null : addGame,
                child: Text(loading ? 'অপেক্ষা করুন...' : 'Add Game'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
