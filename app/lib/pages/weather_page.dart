import '../i18n.dart';

import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';

import '../widgets/app_header.dart';
import '../services/app_storage.dart';
import '../theme.dart';
import '../widgets/current_weather.dart';
import '../widgets/forecast_card.dart';

class WeatherPage extends StatefulWidget {
  const WeatherPage({super.key});

  @override
  State<WeatherPage> createState() => _WeatherPageState();
}

class _WeatherPageState extends State<WeatherPage> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarFormat _format = CalendarFormat.month;
  PageController? _calendarPages;

  Future<void> _addEvent(BuildContext context) async {
    final day = _selectedDay ?? _focusedDay;
    final result = await _showEventDialog(context);
    if (result != null && context.mounted) {
      await AppStorage.perform(context, () => AppStorage.addEvent(day, result));
    }
  }

  Future<Map<String, dynamic>?> _showEventDialog(BuildContext context) {
    return showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: true,
      builder: (context) => _AddEventDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          AppHeader(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: WeatherScope.of(context).refresh,
              child: SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  children: [
                    // Drawn once, then only moved while the page scrolls.
                    RepaintBoundary(child: CurrentWeather()),
                    RepaintBoundary(child: ForecastCard()),
                    SizedBox(height: 6),
                    ValueListenableBuilder<int>(
                      valueListenable: AppStorage.changed,
                      builder: (_, revision, child) =>
                          RepaintBoundary(child: _buildCalendarSection()),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarSection() {
    final events = AppStorage.loadEvents();
    final today = DateTime.now();
    final day = AppStorage.dayKey(_selectedDay ?? _focusedDay);
    return Container(
      decoration: BoxDecoration(
        color: context.farm.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.farm.line),
      ),
      padding: EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(Icons.event_note, color: FarmColors.sun),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  context.tr("Harvest & Farm Calendar"),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: () => _addEvent(context),
              icon: Icon(Icons.add, size: 18),
              label: Text(context.tr("Add Event")),
            ),
          ),
          SizedBox(height: 8),
          Row(
            children: [
              IconButton(
                tooltip: MaterialLocalizations.of(context).previousPageTooltip,
                icon: Icon(Icons.chevron_left),
                onPressed: () => _calendarPages?.previousPage(
                  duration: Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                ),
              ),
              Expanded(
                child: Text(
                  MaterialLocalizations.of(context)
                      .formatMonthYear(_focusedDay),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _format = switch (_format) {
                    CalendarFormat.month => CalendarFormat.twoWeeks,
                    CalendarFormat.twoWeeks => CalendarFormat.week,
                    CalendarFormat.week => CalendarFormat.month,
                  };
                }),
                child: Text(
                  context.tr(switch (_format) {
                    CalendarFormat.month => '2 weeks',
                    CalendarFormat.twoWeeks => 'Week',
                    CalendarFormat.week => 'Month',
                  }),
                ),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).nextPageTooltip,
                icon: Icon(Icons.chevron_right),
                onPressed: () => _calendarPages?.nextPage(
                  duration: Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                ),
              ),
            ],
          ),
          TableCalendar(
            headerVisible: false,
            onCalendarCreated: (controller) => _calendarPages = controller,
            locale: Localizations.localeOf(context).languageCode,
            firstDay: DateTime.utc(today.year - 100, 1, 1),
            lastDay: DateTime.utc(today.year + 100, 12, 31),
            focusedDay: _focusedDay,
            calendarFormat: _format,
            onPageChanged: (day) => setState(() {
              _focusedDay = day;
              _selectedDay = null;
            }),
            onFormatChanged: (format) => setState(() => _format = format),
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
            },
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: TextStyle(
                color: context.farm.muted,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
              weekendStyle: TextStyle(
                color: context.farm.leaf,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            calendarStyle: CalendarStyle(
              outsideDaysVisible: false,
              weekendTextStyle: TextStyle(color: context.farm.leaf),
              todayDecoration: BoxDecoration(
                color: context.farm.soft,
                shape: BoxShape.circle,
              ),
              selectedTextStyle: TextStyle(
                color: context.farm.background,
                fontWeight: FontWeight.w700,
              ),
              todayTextStyle: TextStyle(
                color: context.farm.accent,
                fontWeight: FontWeight.w700,
              ),
              selectedDecoration: BoxDecoration(
                color: context.farm.leaf,
                shape: BoxShape.circle,
              ),
              markerDecoration: BoxDecoration(
                color: FarmColors.sun,
                shape: BoxShape.circle,
              ),
            ),
            eventLoader: (day) => events[AppStorage.dayKey(day)] ?? [],
          ),
          SizedBox(height: 10),
          ...(events[day] ?? []).map(
            (event) => Padding(
              padding: EdgeInsets.symmetric(vertical: 6.0),
              child: Card(
                margin: EdgeInsets.zero,
                color: context.farm.background,
                child: ListTile(
                  leading: _getCategoryIcon(event['category']),
                  title: Text(
                    AppStorage.eventTitle(
                      Localizations.localeOf(context).languageCode,
                      event,
                    ),
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [
                          context.tr(event['category']),
                          // Entries planned on Crop have it in the title.
                          if (event['crop'] case final String crop
                              when !'${event['title']}'.endsWith('• $crop'))
                            context.tr(crop),
                          AppStorage.eventTime(context, event),
                        ].join(' · '),
                      ),
                      if (event['notes'].isNotEmpty)
                        Text(
                          event['notes'],
                          style: TextStyle(fontStyle: FontStyle.italic),
                        ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: Icon(Icons.delete, color: context.farm.bad),
                    onPressed: () => AppStorage.perform(
                      context,
                      () => AppStorage.deleteEvent(day, event),
                    ),
                  ),
                  isThreeLine: event['notes'].isNotEmpty,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _getCategoryIcon(String category) {
    IconData iconData;
    Color iconColor;

    switch (category) {
      case 'Harvest':
        iconData = Icons.agriculture;
        iconColor = Colors.orange;
        break;
      case 'Planting':
        iconData = Icons.grass;
        iconColor = Colors.green;
        break;
      case 'Pruning':
        iconData = Icons.content_cut;
        iconColor = Colors.blueGrey.shade200;
        break;
      case 'Fertilizing':
        iconData = Icons.spa;
        iconColor = Colors.brown;
        break;
      case 'Irrigation':
        iconData = Icons.water_drop;
        iconColor = Colors.blue;
        break;
      case 'Pest Control':
        iconData = Icons.bug_report;
        iconColor = Colors.red;
        break;
      default:
        iconData = Icons.event;
        iconColor = Colors.purple;
    }

    return CircleAvatar(
      backgroundColor: iconColor.withValues(alpha: 0.2),
      child: Icon(iconData, color: iconColor),
    );
  }
}

/// Dialog for adding a farm event. It owns its TextEditingControllers and
/// disposes them in [dispose], i.e. only after the dialog route (including its
/// closing animation) has been removed from the tree.
class _AddEventDialog extends StatefulWidget {
  const _AddEventDialog();

  @override
  State<_AddEventDialog> createState() => _AddEventDialogState();
}

class _AddEventDialogState extends State<_AddEventDialog> {
  final TextEditingController titleController = TextEditingController();
  final TextEditingController notesController = TextEditingController();
  String selectedCategory = 'Harvest';
  final List<String> crops = [
    for (final crop in AppStorage.farmCrops) crop['name'] as String,
  ];

  /// Empty when the event is not about one crop.
  late String selectedCrop = crops.contains(AppStorage.activeCropName)
      ? AppStorage.activeCropName!
      : '';
  TimeOfDay selectedTime = TimeOfDay.now();

  @override
  void dispose() {
    titleController.dispose();
    notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.tr("Add Farm Event")),
      content: SingleChildScrollView(
        child: SizedBox(
          width: MediaQuery.of(context).size.width * 0.8,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: InputDecoration(
                  labelText: context.tr("Event Title"),
                  hintText: context.tr("Enter event title"),
                ),
              ),
              SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedCategory,
                decoration: InputDecoration(labelText: context.tr("Category")),
                items:
                    [
                          'Harvest',
                          'Planting',
                          'Pruning',
                          'Fertilizing',
                          'Irrigation',
                          'Pest Control',
                          'Other',
                        ]
                        .map(
                          (category) => DropdownMenuItem(
                            value: category,
                            child: Text(context.tr(category)),
                          ),
                        )
                        .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      selectedCategory = value;
                    });
                  }
                },
              ),
              if (crops.isNotEmpty) ...[
                SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedCrop,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: context.tr('Crop')),
                  items: [
                    for (final crop in {...crops, ''})
                      DropdownMenuItem(
                        value: crop,
                        child: Text(
                          context.tr(crop.isEmpty ? 'No specific crop' : crop),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    selectedCrop = value ?? '';
                  }),
                ),
              ],
              SizedBox(height: 12),
              ListTile(
                title: Text(context.tr("Time")),
                subtitle: Text(selectedTime.format(context)),
                trailing: Icon(Icons.access_time),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: selectedTime,
                  );
                  if (picked != null) {
                    setState(() {
                      selectedTime = picked;
                    });
                  }
                },
              ),
              SizedBox(height: 12),
              TextField(
                controller: notesController,
                decoration: InputDecoration(
                  labelText: context.tr("Notes"),
                  hintText: context.tr("Add additional details"),
                ),
                maxLines: 3,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr("Cancel")),
        ),
        ElevatedButton(
          onPressed: () {
            final title = titleController.text.trim();
            if (title.isNotEmpty) {
              Navigator.pop(context, {
                'title': title,
                'category': selectedCategory,
                if (selectedCrop.isNotEmpty) 'crop': selectedCrop,
                'minutes': selectedTime.hour * 60 + selectedTime.minute,
                'notes': notesController.text.trim(),
              });
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(context.tr("Please enter an event title")),
                ),
              );
            }
          },
          child: Text(context.tr("Save")),
        ),
      ],
    );
  }
}
