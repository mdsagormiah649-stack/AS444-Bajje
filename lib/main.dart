import 'dart:math';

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
      title: 'AS444 Bajje',
      debugShowCheckedModeBanner: false,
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
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasData) return const HomePage();
        return const LoginPage();
      },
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

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> login() async {
    if (loading) return;
    setState(() => loading = true);

    try {
      final result =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );

      await result.user!.reload();
      final user = FirebaseAuth.instance.currentUser!;

      if (!user.emailVerified) {
        await user.sendEmailVerification();
        await FirebaseAuth.instance.signOut();
        showMessage('ইমেইল যাচাই করে আবার Login করুন।');
      }
    } catch (e) {
      showMessage('Login সমস্যা: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> register() async {
    if (loading) return;
    setState(() => loading = true);

    try {
      final result =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(result.user!.uid)
          .set({
        'email': email.text.trim(),
        'walletPoints': 1000,
        'history': [],
        'createdAt': FieldValue.serverTimestamp(),
      });

      await result.user!.sendEmailVerification();
      await FirebaseAuth.instance.signOut();

      showMessage('Account তৈরি হয়েছে। ইমেইল যাচাই করুন।');
    } catch (e) {
      showMessage('Registration সমস্যা: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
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
              const Icon(
                Icons.sports_esports,
                size: 75,
                color: Colors.deepPurple,
              ),
              const Text(
                'AS444 Bajje',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 25),
              TextField(
                controller: email,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 15),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: loading ? null : login,
                  child: const Text('Login'),
                ),
              ),
              TextButton(
                onPressed: loading ? null : register,
                child: const Text('Create New Account'),
              ),
              if (loading)
                const CircularProgressIndicator(),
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
              title: const Text('My Profile'),
              subtitle: Text(user.email ?? ''),
            ),
          ),
          const DemoWallet(),
          if (isAdmin)
            Card(
              child: ListTile(
                leading: const Icon(Icons.admin_panel_settings),
                title: const Text('Admin Panel'),
                trailing: const Icon(Icons.arrow_forward_ios),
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
            child: Text(
              'Available Games',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const GameList(),
        ],
      ),
    );
  }
}

class DemoWallet extends StatefulWidget {
  const DemoWallet({super.key});

  @override
  State<DemoWallet> createState() => _DemoWalletState();
}

class _DemoWalletState extends State<DemoWallet> {
  bool loading = false;

  DocumentReference get userDoc =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser!.uid);

  Future<void> changePoints(int amount, String type) async {
    if (loading) return;
    setState(() => loading = true);

    try {
      await FirebaseFirestore.instance.runTransaction(
        (transaction) async {
          final snapshot = await transaction.get(userDoc);
          final data =
              snapshot.data() as Map<String, dynamic>? ?? {};

          final current =
              (data['walletPoints'] as num?)?.toInt() ?? 1000;

          if (current + amount < 0) {
            throw Exception('পর্যাপ্ত Demo Points নেই');
          }

          transaction.set(
            userDoc,
            {
              'email': FirebaseAuth.instance.currentUser!.email,
              'walletPoints': current + amount,
              'history': FieldValue.arrayUnion([
                {
                  'type': type,
                  'points': amount.abs(),
                  'time': Timestamp.now(),
                }
              ]),
            },
            SetOptions(merge: true),
          );
        },
      );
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
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot>(
      stream: userDoc.snapshots(),
      builder: (context, snapshot) {
        final data =
            snapshot.data?.data() as Map<String, dynamic>? ?? {};

        final points =
            (data['walletPoints'] as num?)?.toInt() ?? 1000;

        final history = (data['history'] as List?) ?? [];

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MY DEMO WALLET',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$points Demo Points',
                  style: const TextStyle(
                    fontSize: 27,
                    color: Colors.deepPurple,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text('পরীক্ষামূলক পয়েন্ট — আসল টাকা নয়'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: loading
                            ? null
                            : () => changePoints(
                                  100,
                                  'Demo Deposit',
                                ),
                        child: const Text('Add 100'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: loading
                            ? null
                            : () => changePoints(
                                  -50,
                                  'Demo Withdraw',
                                ),
                        child: const Text('Withdraw 50'),
                      ),
                    ),
                  ],
                ),
                const Divider(),
                const Text(
                  'Transaction History',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                if (history.isEmpty)
                  const Text('এখনো কোনো লেনদেন হয়নি'),
                ...history.reversed.take(10).map((item) {
                  final entry =
                      Map<String, dynamic>.from(item as Map);

                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.history),
                    title: Text(entry['type']?.toString() ?? ''),
                    trailing: Text('${entry['points']} Points'),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}

class GameList extends StatelessWidget {
  const GameList({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('games')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text('Game লোড হয়নি: ${snapshot.error}');
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final games = snapshot.data?.docs ?? [];

        if (games.isEmpty) {
          return const Text('কোনো Game নেই');
        }

        return Column(
          children: games.map((doc) {
            final data = doc.data();
            final gameName =
                data['name']?.toString() ?? 'Game';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.sports_esports,
                          size: 32,
                          color: Colors.deepPurple,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            gameName,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      data['description']?.toString() ?? '',
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('PLAY GAME'),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DemoSlotPage(
                                gameName: gameName,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class DemoSlotPage extends StatefulWidget {
  final String gameName;

  const DemoSlotPage({
    super.key,
    required this.gameName,
  });

  @override
  State<DemoSlotPage> createState() => _DemoSlotPageState();
}

class _DemoSlotPageState extends State<DemoSlotPage> {
  final Random random = Random();

  final List<String> symbols = [
    '🍒',
    '🍋',
    '🍇',
    '🔔',
    '⭐',
    '7️⃣',
  ];

  List<String> reels = ['🍒', '🍋', '🍇'];
  String result = 'Spin চাপ দিয়ে খেলুন';

  void spin() {
    setState(() {
      reels = List.generate(
        3,
        (_) => symbols[random.nextInt(symbols.length)],
      );

      if (reels[0] == reels[1] && reels[1] == reels[2]) {
        result = 'অভিনন্দন! তিনটি একই চিহ্ন!';
      } else {
        result = 'আবার চেষ্টা করুন!';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.gameName)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'AS444 LUCKY SLOT',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 35),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: reels.map((symbol) {
                  return Container(
                    margin: const EdgeInsets.all(5),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Colors.deepPurple,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      symbol,
                      style: const TextStyle(fontSize: 42),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 25),
              Text(
                result,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 25),
              ElevatedButton(
                onPressed: spin,
                child: const Text('SPIN'),
              ),
              const SizedBox(height: 15),
              const Text('Demo Game — কোনো আসল টাকা নয়'),
            ],
          ),
        ),
      ),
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
    if (name.text.trim().isEmpty || loading) return;

    setState(() => loading = true);

    try {
      final user = FirebaseAuth.instance.currentUser!;

      final admin = await FirebaseFirestore.instance
          .collection('admins')
          .doc(user.uid)
          .get();

      if (!admin.exists || admin.data()?['enabled'] != true) {
        throw Exception('Admin অনুমতি নেই');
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
        child: ListView(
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
                child: const Text('Add Game'),
              ),
            ),
            if (loading)
              const Center(child: CircularProgressIndicator()),
          ],
        ),
      ),
    );
  }
}
