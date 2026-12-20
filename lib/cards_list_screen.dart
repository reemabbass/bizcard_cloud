// "My cards": a live list of all the cards in Firestore.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'biz_card.dart';
import 'card_screen.dart';
import 'cards_db.dart';

class CardsListScreen extends StatefulWidget {
  const CardsListScreen({super.key});

  @override
  State<CardsListScreen> createState() => _CardsListScreenState();
}

class _CardsListScreenState extends State<CardsListScreen> {
  // ===== Delete: ask first, then delete =====
  Future<void> _askDelete(BizCard card) async {
    // showDialog waits until the dialog is closed, and returns
    // what the button sent with Navigator.pop: true or false.
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('מחיקת כרטיס'),
        content: Text('למחוק את הכרטיס של ${card.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ביטול'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('מחק'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      final ref = CardsDb.cards.doc(card.id);
      // Keep the original timestamp and any fields outside the BizCard model.
      final original = (await ref.get()).data();
      if (original == null) return;
      original.remove('id');
      await ref.delete();
      if (!mounted) return;
      _showMessage(
        'נמחק',
        action: SnackBarAction(
          label: 'ביטול',
          onPressed: () async {
            try {
              await CardsDb.cards.doc(card.id).set(original);
            } on FirebaseException catch (e) {
              if (!mounted) return;
              _showMessage('שחזור הכרטיס נכשל: ${e.code}');
            }
          },
        ),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      _showMessage('Firestore: ${e.code}');
    }
  }

  // A short message at the bottom. An older message is removed first.
  void _showMessage(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text), action: action));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('הכרטיסים שלי')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('כרטיס חדש'),
                // The form is under this screen, and it is already empty.
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
          Expanded(
            // ===== Read: a live stream from Firestore =====
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: CardsDb.cards
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Firestore: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final cards = snapshot.data!.docs.map(BizCard.fromDoc).toList();
                if (cards.isEmpty) {
                  return const Center(
                    child: Text('אין עדיין כרטיסים. צרו את הראשון!'),
                  );
                }
                final countText = '${cards.length} כרטיסים בענן';
                return Column(
                  children: [
                    Text(countText),
                    Expanded(
                      child: ListView(
                        children: [
                          for (final card in cards)
                            ListTile(
                              leading: const Icon(Icons.badge_outlined),
                              title: Text(card.name),
                              subtitle: Text(card.job),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        CardScreen(card: card),
                                  ),
                                );
                              },
                              onLongPress: () {
                                _askDelete(card);
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
