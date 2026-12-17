import '../i18n.dart';

import 'package:material_ui/material_ui.dart';

import '../services/app_storage.dart';
import '../theme.dart';
import '../services/notification_page.dart';
import '../pages/farmer_community_page.dart';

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
      MaterialPageRoute(builder: (_) => NotificationPage()),
    );
  }

  // Add navigation to Farmer Community
  void _onCommunityTap(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => FarmerCommunityPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // On narrow phones the community button shows only its icon so the
    // header fits without overflowing.
    final showCommunityLabel = MediaQuery.sizeOf(context).width >= 400;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 8, 4),
      child: Row(
        children: [
          // Logo
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.farm.ink,
              border: Border.all(color: context.farm.line),
            ),
            child: Center(
              child: Image.asset(
                'assets/logo.png',
                cacheWidth: 96,
                width: 36,
                height: 36,
                fit: BoxFit.contain,
              ),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(_getGreeting()),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: context.farm.muted, fontSize: 13),
                ),
                ValueListenableBuilder<int>(
                  valueListenable: AppStorage.changed,
                  builder: (context, _, child) => Text(
                    AppStorage.profileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.farm.ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8),
          // Community button
          Tooltip(
            message: context.tr("Farm notes"),
            child: GestureDetector(
              onTap: () => _onCommunityTap(context),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: context.farm.soft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.sticky_note_2_outlined,
                      color: context.farm.accent,
                      size: 18,
                    ),
                    if (showCommunityLabel) ...[
                      SizedBox(width: 6),
                      Text(
                        context.tr("Farm notes"),
                        style: TextStyle(
                          color: context.farm.accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: 4),
          // Notification icon
          IconButton(
            tooltip: context.tr('Calendar reminders'),
            color: context.farm.accent,
            icon: Icon(Icons.notifications_none_rounded),
            onPressed: () => _onNotificationTap(context),
          ),
        ],
      ),
    );
  }
}
