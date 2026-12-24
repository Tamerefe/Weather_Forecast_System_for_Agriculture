import '../i18n.dart';

import 'package:material_ui/material_ui.dart';

import '../services/app_storage.dart';
import '../widgets/confirm_delete.dart';

class FarmerCommunityPage extends StatefulWidget {
  const FarmerCommunityPage({super.key});
  @override
  State<FarmerCommunityPage> createState() => _NotesState();
}

class _NotesState extends State<FarmerCommunityPage> {
  final input = TextEditingController();
  bool saving = false;
  Future<void> _save() async {
    final message = input.text.trim();
    if (saving || message.isEmpty) return;
    setState(() => saving = true);
    final now = DateTime.now();
    final time =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    await AppStorage.perform(context, () async {
      await AppStorage.addNote(message, time, day: now);
      if (mounted && input.text.trim() == message) input.clear();
    });
    if (mounted) setState(() => saving = false);
  }

  Future<void> _delete(Map<String, dynamic> note) async {
    if (!await confirmDelete(context, context.tr('Delete this note?')) ||
        !mounted) {
      return;
    }
    await AppStorage.perform(context, () => AppStorage.deleteNote(note));
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('Farm notes'))),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(context.tr('Private notes saved on this device')),
          ),
          Expanded(
            child: ValueListenableBuilder<int>(
              valueListenable: AppStorage.changed,
              builder: (context, _, child) {
                final notes = AppStorage.notes;
                return ListView.builder(
                  reverse: true,
                  itemCount: notes.length,
                  itemBuilder: (context, i) {
                    final n = notes[notes.length - i - 1];
                    final day = DateTime.tryParse('${n['date']}');
                    return ListTile(
                      title: Text(n['message']),
                      subtitle: Text(
                        [
                          if (day != null)
                            MaterialLocalizations.of(context)
                                .formatMediumDate(day),
                          n['time'],
                        ].join(' · '),
                      ),
                      trailing: IconButton(
                        tooltip: context.tr('Delete note'),
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _delete(n),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: input,
                  decoration: InputDecoration(
                    labelText: context.tr('Farm note'),
                  ),
                ),
              ),
              IconButton(
                onPressed: saving ? null : _save,
                tooltip: context.tr('Save note'),
                icon: const Icon(Icons.send),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
