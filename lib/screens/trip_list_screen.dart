import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/trip_model.dart';
import '../viewmodels/trip_view_model.dart';
import 'add_trip_screen.dart';
import 'edit_trip_screen.dart';

class TripListScreen extends StatefulWidget {
  const TripListScreen({super.key});

  @override
  State<TripListScreen> createState() => _TripListScreenState();
}

class _TripListScreenState extends State<TripListScreen> {
  final TextEditingController searchController = TextEditingController();

  bool favoritesOnly = false;
  String searchText = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  IconData getTransportIcon(String mode) {
    switch (mode) {
      case 'Walking':
        return Icons.directions_walk;
      case 'Cycling':
        return Icons.directions_bike;
      default:
        return Icons.directions_car;
    }
  }

  Future<void> deleteTrip(
      TripModel trip,
      TripViewModel viewModel,
      ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Trip'),
        content: Text(
          'Are you sure you want to delete "${trip.tripName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      await viewModel.deleteTrip(trip.id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Trip deleted successfully'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TripViewModel(),
      child: Consumer<TripViewModel>(
        builder: (context, viewModel, child) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  controller: searchController,
                  onChanged: (value) {
                    setState(() {
                      searchText = value.trim().toLowerCase();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search trips...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        setState(() => searchText = '');
                      },
                    ),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('All Trips'),
                      selected: !favoritesOnly,
                      onSelected: (_) {
                        setState(() => favoritesOnly = false);
                      },
                    ),
                    const SizedBox(width: 10),
                    FilterChip(
                      label: const Text('Favorites'),
                      selected: favoritesOnly,
                      onSelected: (_) {
                        setState(() => favoritesOnly = true);
                      },
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Add trip',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AddTripScreen(),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.add_circle,
                        color: Colors.blue,
                        size: 30,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: StreamBuilder<List<TripModel>>(
                  stream: viewModel.getTrips(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Text(
                          'Unable to load trips: ${snapshot.error}',
                        ),
                      );
                    }

                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    final allTrips = snapshot.data ?? [];

                    final filteredTrips = allTrips.where((trip) {
                      final matchesSearch =
                          trip.tripName.toLowerCase().contains(searchText) ||
                              trip.startLocation.toLowerCase().contains(searchText) ||
                              trip.transportMode.toLowerCase().contains(searchText);

                      return matchesSearch &&
                          (!favoritesOnly || trip.isFavorite);
                    }).toList();

                    if (filteredTrips.isEmpty) {
                      return Center(
                        child: Text(
                          allTrips.isEmpty
                              ? 'No saved trips yet.\nPress + to add your first trip.'
                              : 'No matching trips found.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                            height: 1.8,
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: filteredTrips.length,
                      itemBuilder: (context, index) {
                        final trip = filteredTrips[index];

                        return Card(
                          color: const Color(0xFF111F35),
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: Icon(
                              getTransportIcon(trip.transportMode),
                              color: Colors.blue,
                              size: 28,
                            ),

                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(trip.tripName),
                                ),
                                if (trip.isFavorite)
                                  const Icon(
                                    Icons.favorite,
                                    color: Colors.red,
                                    size: 18,
                                  ),
                              ],
                            ),

                            subtitle: Text(
                              '${trip.startLocation} • '
                                  '${trip.distance.toStringAsFixed(2)} KM • '
                                  '${(trip.duration / 60).round()} min\n'
                                  '${trip.transportMode}',
                            ),

                            isThreeLine: true,

                            trailing: PopupMenuButton<String>(
                              onSelected: (value) async {
                                if (value == 'edit') {
                                  await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          EditTripScreen(trip: trip),
                                    ),
                                  );
                                } else if (value == 'delete') {
                                  await deleteTrip(trip, viewModel);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}