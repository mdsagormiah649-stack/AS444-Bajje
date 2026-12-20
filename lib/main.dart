import 'dart:math';
class GameList extends StatelessWidget {
  const GameList({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('games').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Text('Game লোড হয়নি');
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data!.docs.isEmpty) {
          return const Text('কোনো Game নেই');
        }

        return Column(
          children: snapshot.data!.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final gameName = data['name']?.toString() ?? 'Game';

            return Card(
              child: ListTile(
                leading: const Icon(Icons.sports_esports),
                title: Text(gameName),
                subtitle: Text(
                  data['description']?.toString() ?? '',
                ),
                trailing: ElevatedButton(
                  child: const Text('Play'),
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
  final symbols = ['🍒', '🍋', '🍇', '🔔', '⭐', '7️⃣'];
  final random = Random();

  List<String> reels = ['🍒', '🍋', '🍇'];
  String result = 'Spin চাপ দিয়ে খেলুন';
  bool spinning = false;

  void spin() {
    if (spinning) return;

    setState(() {
      spinning = true;
      reels = List.generate(
        3,
        (_) => symbols[random.nextInt(symbols.length)],
      );

      if (reels[0] == reels[1] && reels[1] == reels[2]) {
        result = 'অভিনন্দন! তিনটি একই চিহ্ন!';
      } else {
        result = 'আবার চেষ্টা করুন!';
      }

      spinning = false;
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
                onPressed: spinning ? null : spin,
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
