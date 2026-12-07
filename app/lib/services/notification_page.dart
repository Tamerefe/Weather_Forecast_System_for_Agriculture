import 'package:flutter/material.dart';

/// Demo notifications. The header badge shows how many there are.
const List<({IconData icon, Color color, String title, String time})>
    kNotifications = [
  (
    icon: Icons.info,
    color: Colors.green,
    title: 'Your irrigation schedule was updated.',
    time: '2 hours ago',
  ),
  (
    icon: Icons.warning,
    color: Colors.orange,
    title: 'Possible frost tomorrow night!',
    time: '1 day ago',
  ),
  (
    icon: Icons.cloud,
    color: Colors.blue,
    title: 'Rain forecasted for Thursday.',
    time: '3 days ago',
  ),
];

class NotificationPage extends StatelessWidget {
  const NotificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          for (final n in kNotifications)
            ListTile(
              leading: Icon(n.icon, color: n.color),
              title: Text(n.title),
              subtitle: Text(n.time),
            ),
        ],
      ),
    );
  }
}
