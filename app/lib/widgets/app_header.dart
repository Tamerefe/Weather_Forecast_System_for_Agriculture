import 'package:flutter/material.dart';
import '../app_config.dart';
import '../services/notification_page.dart';
import '../pages/farmer_community_page.dart'; // Add this import for the community page

class AppHeader extends StatelessWidget {
  const AppHeader({super.key});

  // Get greeting based on time of day
  String _getGreeting() {
    final hour = DateTime.now().hour;

    if (hour >= 5 && hour < 12) {
      return "Good Morning!";
    } else if (hour >= 12 && hour < 18) {
      return "Good Afternoon!";
    } else if (hour >= 18 && hour < 22) {
      return "Good Evening!";
    } else {
      return "Good Night!";
    }
  }

  void _onNotificationTap(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationPage()),
    );
  }

  // Add navigation to Farmer Community
  void _onCommunityTap(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FarmerCommunityPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // On narrow phones the community button shows only its icon so the
    // header fits without overflowing.
    final showCommunityLabel = MediaQuery.sizeOf(context).width >= 400;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      child: Row(
        children: [
          // Logo
          Container(
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color.fromRGBO(255, 255, 255, 0.9),
            ),
            child: Center(
              child: Image.asset(
                'assets/logo.png',
                width: 32,
                height: 32,
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getGreeting(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                  ),
                ),
                const Text(
                  kUserName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Community button
          Tooltip(
            message: "Farmer community",
            child: GestureDetector(
              onTap: () => _onCommunityTap(context),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.shade700,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.people, color: Colors.white, size: 18),
                    if (showCommunityLabel) ...[
                      const SizedBox(width: 4),
                      const Text(
                        "Farmer community",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Notification icon
          GestureDetector(
            onTap: () => _onNotificationTap(context),
            child: Stack(
              children: [
                const Icon(Icons.notifications, color: Colors.green, size: 30),
                Positioned(
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      '${kNotifications.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
