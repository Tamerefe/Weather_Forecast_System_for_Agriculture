import '../i18n.dart';

import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';

import '../widgets/app_header.dart';
import '../services/app_storage.dart';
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
      builder: (context) => const _AddEventDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const AppHeader(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: WeatherScope.of(context).refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const CurrentWeather(),
                    const ForecastCard(),
                    const SizedBox(height: 16),
                    ValueListenableBuilder<int>(
                      valueListenable: AppStorage.changed,
                      builder: (_, revision, child) => _buildCalendarSection(),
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
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F2027), Color(0xFF203A43)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  context.tr("Harvest & Farm Calendar"),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _addEvent(context),
                child: Text(context.tr("Add Event")),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              IconButton(
                tooltip: MaterialLocalizations.of(context).previousPageTooltip,
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _calendarPages?.previousPage(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                ),
              ),
              Expanded(
                child: Text(
                  MaterialLocalizations.of(context)
                      .formatMonthYear(_focusedDay),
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
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _calendarPages?.nextPage(
                  duration: const Duration(milliseconds: 250),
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
            calendarStyle: const CalendarStyle(
              todayDecoration: BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
              ),
              selectedDecoration: BoxDecoration(
                color: Colors.orange,
                shape: BoxShape.circle,
              ),
            ),
            eventLoader: (day) => events[AppStorage.dayKey(day)] ?? [],
          ),
          const SizedBox(height: 10),
          ...(events[day] ?? []).map(
            (event) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0),
              child: Card(
                elevation: 2,
                child: ListTile(
                  leading: _getCategoryIcon(event['category']),
                  title: Text(
                    event['title'],
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${context.tr(event['category'])} · ${AppStorage.eventTime(context, event)}",
                      ),
                      if (event['notes'].isNotEmpty)
                        Text(
                          event['notes'],
                          style: const TextStyle(fontStyle: FontStyle.italic),
                        ),
                    ],
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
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
        iconColor = Colors.blueGrey;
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
              const SizedBox(height: 12),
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
              const SizedBox(height: 12),
              ListTile(
                title: Text(context.tr("Time")),
                subtitle: Text(selectedTime.format(context)),
                trailing: const Icon(Icons.access_time),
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
              const SizedBox(height: 12),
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
