import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

const adminEmail = 'mdsagormiah649@gmail.com';

const bg = Color(0xFF10051B);
const panel = Color(0xFF241039);
const purple = Color(0xFF8119C5);
const gold = Color(0xFFFFC14D);

void main() async {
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
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: purple,
          brightness: Brightness.dark,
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
        return snapshot.hasData
            ? const HomePage()
            : const LoginPage();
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

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> login() async {
    setState(() => loading = true);
    try {
      final result =
          await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );
      await result.user!.reload();
      if (!FirebaseAuth.instance.currentUser!.emailVerified) {
        await FirebaseAuth.instance.currentUser!.sendEmailVerification();
        await FirebaseAuth.instance.signOut();
        message('ইমেইল যাচাই করে আবার Login করুন।');
      }
    } catch (e) {
      message('Login সমস্যা: $e');
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> register() async {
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
      message('ইমেইল যাচাই করে Login করুন।');
    } catch (e) {
      message('সমস্যা: $e');
    }
    if (mounted) setState(() => loading = false);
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
          padding: const EdgeInsets.all(25),
          child: Column(
            children: [
              const Icon(Icons.casino, size: 80, color: gold),
              const Text(
                'AS444 BAJJE',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: gold,
                ),
              ),
              const SizedBox(height: 25),
              TextField(
                controller: email,
                decoration: const InputDecoration(
                  labelText: 'Email',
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
              ElevatedButton(
                onPressed: loading ? null : login,
                child: const Text('LOGIN'),
              ),
              TextButton(
                onPressed: loading ? null : register,
                child: const Text('CREATE ACCOUNT'),
              ),
              if (loading) const CircularProgressIndicator(),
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
        backgroundColor: const Color(0xFF1B082B),
        title: const Text(
          'AS444 BAJJE',
          style: TextStyle(
            color: gold,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle),
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('My Profile'),
                  content: Text(user.email ?? ''),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: Column(
        children: [
          const DemoWallet(),
          if (isAdmin)
            ListTile(
              tileColor: panel,
              leading: const Icon(
                Icons.admin_panel_settings,
                color: gold,
              ),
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
          const Expanded(child: GameLobby()),
        ],
      ),
    );
  }
}

class DemoWallet extends StatelessWidget {
  const DemoWallet({super.key});

  Future<void> changePoints(
    BuildContext context,
    int amount,
    String type,
  ) async {
    final user = FirebaseAuth.instance.currentUser!;
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);

    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(ref);
        final data = snap.data() ?? {};
        final current =
            (data['walletPoints'] as num?)?.toInt() ?? 1000;

        if (current + amount < 0) {
          throw Exception('পর্যাপ্ত Demo Points নেই');
        }

        tx.set(ref, {
          'email': user.email,
          'walletPoints': current + amount,
          'history': FieldValue.arrayUnion([
            {
              'type': type,
              'points': amount.abs(),
              'time': Timestamp.now(),
            }
          ]),
        }, SetOptions(merge: true));
      });
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('সমস্যা: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);

    return StreamBuilder<DocumentSnapshot>(
      stream: ref.snapshots(),
      builder: (context, snapshot) {
        final data =
            snapshot.data?.data() as Map<String, dynamic>? ?? {};
        final points =
            (data['walletPoints'] as num?)?.toInt() ?? 1000;

        return Container(
          color: panel,
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              const Icon(Icons.account_balance_wallet, color: gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$points Demo Points',
                  style: const TextStyle(
                    color: gold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: () =>
                    changePoints(context, 100, 'Demo Deposit'),
                child: const Text('+100'),
              ),
              TextButton(
                onPressed: () =>
                    changePoints(context, -50, 'Demo Withdraw'),
                child: const Text('-50'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class GameLobby extends StatefulWidget {
  const GameLobby({super.key});

  @override
  State<GameLobby> createState() => _GameLobbyState();
}

class _GameLobbyState extends State<GameLobby> {
  final categories = [
    'Hot',
    'Favorites',
    'Bingo',
    'Slots',
    'Fishing',
  ];

  final providers = [
    'All', 'JILI', 'PG', 'FC', 'PP', 'BTG', 'NG',
    'JDB', 'BNG', 'KA', 'AMBS', 'CG', 'RLX', 'WD',
  ];

  final search = TextEditingController();
  String category = 'Hot';
  String provider = 'All';
  final Set<String> favorites = {};

  IconData categoryIcon(String name) {
    switch (name) {
      case 'Hot':
        return Icons.local_fire_department;
      case 'Favorites':
        return Icons.favorite;
      case 'Bingo':
        return Icons.grid_view;
      case 'Slots':
        return Icons.casino;
      default:
        return Icons.set_meal;
    }
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          color: const Color(0xFF1B082B),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 92,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: categories.map((item) {
                      final selected = category == item;
                      return GestureDetector(
                        onTap: () => setState(() => category = item),
                        child: Container(
                          width: 83,
                          margin: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: selected ? purple : panel,
                            borderRadius: BorderRadius.circular(16),
                            border: selected
                                ? Border.all(color: gold, width: 2)
                                : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(categoryIcon(item), color: gold, size: 30),
                              const SizedBox(height: 5),
                              Text(
                                item,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              IconButton(
                onPressed: () {
                  showSearch(
                    context: context,
                    delegate: GameSearchDelegate(),
                  );
                },
                icon: const Icon(Icons.search, color: gold),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('games')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text('Game লোড সমস্যা: ${snapshot.error}'),
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final allGames = snapshot.data!.docs;
              final filtered = allGames.where((doc) {
                final data = doc.data();
                final p = (data['provider'] ?? 'JILI').toString();
                final c = (data['category'] ?? 'Slots').toString();
                final isFav = favorites.contains(doc.id);

                final categoryMatch =
                    category == 'Hot' ||
                    (category == 'Favorites' && isFav) ||
                    c.toLowerCase() == category.toLowerCase();

                final providerMatch =
                    provider == 'All' ||
                    p.toUpperCase() == provider.toUpperCase();

                return categoryMatch && providerMatch;
              }).toList();

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 92,
                    child: ListView(
                      children: providers.map((p) {
                        final selected = provider == p;
                        return GestureDetector(
                          onTap: () => setState(() => provider = p),
                          child: Container(
                            margin: const EdgeInsets.only(
                              left: 5, right: 5, top: 5,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            color: selected ? purple : panel,
                            child: Center(
                              child: Text(
                                p,
                                style: TextStyle(
                                  color: selected ? gold : Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(
                            child: Text(
                              'এই বিভাগে এখনো কোনো Game যোগ হয়নি।',
                              textAlign: TextAlign.center,
                            ),
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.all(7),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              childAspectRatio: .78,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                            ),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final doc = filtered[index];
                              final data = doc.data();
                              final name =
                                  data['name']?.toString() ?? 'Game';
                              final description =
                                  data['description']?.toString() ?? '';
                              final p =
                                  data['provider']?.toString() ?? 'JILI';
                              final fav = favorites.contains(doc.id);

                              return Container(
                                decoration: BoxDecoration(
                                  color: panel,
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(
                                    color: purple,
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: Stack(
                                        children: [
                                          Container(
                                            width: double.infinity,
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [
                                                  Color(0xFF5A168A),
                                                  Color(0xFF210A39),
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Icon(
                                              Icons.casino,
                                              size: 62,
                                              color: gold,
                                            ),
                                          ),
                                          Positioned(
                                            top: 5,
                                            left: 5,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.all(4),
                                              color: Colors.orange,
                                              child: Text(
                                                p,
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                          Positioned(
                                            top: 0,
                                            right: 0,
                                            child: IconButton(
                                              onPressed: () {
                                                setState(() {
                                                  if (fav) {
                                                    favorites.remove(doc.id);
                                                  } else {
                                                    favorites.add(doc.id);
                                                  }
                                                });
                                              },
                                              icon: Icon(
                                                fav
                                                    ? Icons.favorite
                                                    : Icons.favorite_border,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(5),
                                      child: Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                      ),
                                      child: Text(
                                        description,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                    ),
                                    SizedBox(
                                      width: double.infinity,
                                      child: TextButton(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => DemoSlotPage(
                                                gameName: name,
                                              ),
                                            ),
                                          );
                                        },
                                        child: const Text(
                                          '▶ PLAY',
                                          style: TextStyle(color: gold),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class GameSearchDelegate extends SearchDelegate {
  @override
  String get searchFieldLabel => 'গেম খুঁজুন';

  @override
  List<Widget>? buildActions(BuildContext context) => [
    IconButton(
      onPressed: () => query = '',
      icon: const Icon(Icons.clear),
    ),
  ];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
    onPressed: () => close(context, null),
    icon: const Icon(Icons.arrow_back),
  );

  @override
  Widget buildResults(BuildContext context) => _results();

  @override
  Widget buildSuggestions(BuildContext context) => _results();

  Widget _results() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('games').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final games = snapshot.data!.docs.where((doc) {
          final name = (doc.data()['name'] ?? '').toString();
          return name.toLowerCase().contains(query.toLowerCase());
        }).toList();

        return ListView(
          children: games.map((doc) {
            return ListTile(
              leading: const Icon(Icons.casino, color: gold),
              title: Text(doc.data()['name']?.toString() ?? ''),
              onTap: () {
                close(context, null);
              },
            );
          }).toList(),
        );
      },
    );
  }
}

class DemoSlotPage extends StatefulWidget {
  final String gameName;

  const DemoSlotPage({super.key, required this.gameName});

  @override
  State<DemoSlotPage> createState() => _DemoSlotPageState();
}

class _DemoSlotPageState extends State<DemoSlotPage> {
  final random = Random();
  final symbols = ['🍒', '🍋', '🍇', '🔔', '⭐', '7️⃣'];
  List<String> reels = ['🍒', '🍋', '🍇'];
  String result = 'SPIN চাপ দিয়ে খেলুন';

  void spin() {
    setState(() {
      reels = List.generate(
        3,
        (_) => symbols[random.nextInt(symbols.length)],
      );
      result = reels[0] == reels[1] && reels[1] == reels[2]
          ? 'অভিনন্দন! তিনটি একই চিহ্ন!'
          : 'আবার চেষ্টা করুন!';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.gameName)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'AS444 LUCKY SLOT',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: gold,
              ),
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: reels.map((s) {
                return Container(
                  margin: const EdgeInsets.all(5),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    border: Border.all(color: purple, width: 3),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Text(s, style: const TextStyle(fontSize: 45)),
                );
              }).toList(),
            ),
            const SizedBox(height: 25),
            Text(result, style: const TextStyle(fontSize: 19)),
            const SizedBox(height: 25),
            ElevatedButton(
              onPressed: spin,
              child: const Text('SPIN'),
            ),
            const SizedBox(height: 20),
            const Text('Demo Game — কোনো আসল টাকা নয়'),
          ],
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
  final provider = TextEditingController(text: 'JILI');
  final category = TextEditingController(text: 'Slots');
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

      if (admin.data()?['enabled'] != true) {
        throw Exception('Admin অনুমতি নেই');
      }

      await FirebaseFirestore.instance.collection('games').add({
        'name': name.text.trim(),
        'description': description.text.trim(),
        'provider': provider.text.trim().toUpperCase(),
        'category': category.text.trim(),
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
    }

    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    provider.dispose();
    category.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin Panel')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          TextField(
            controller: name,
            decoration: const InputDecoration(
              labelText: 'Game Name',
            ),
          ),
          TextField(
            controller: description,
            decoration: const InputDecoration(
              labelText: 'Game Description',
            ),
          ),
          TextField(
            controller: provider,
            decoration: const InputDecoration(
              labelText: 'Provider (JILI / PG / FC)',
            ),
          ),
          TextField(
            controller: category,
            decoration: const InputDecoration(
              labelText: 'Category (Hot / Slots / Bingo / Fishing)',
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: loading ? null : addGame,
            child: const Text('ADD GAME'),
          ),
          if (loading)
            const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
