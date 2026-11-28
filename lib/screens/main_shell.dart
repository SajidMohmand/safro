import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../services/db.dart';
import 'home_tab.dart';
import 'plans_tab.dart';
import 'safety_tab.dart';
import 'trips_tab.dart';
import 'trip_screen.dart';

/// Lets one tab ask another to open (e.g. Home driver card -> Plans tab).
class AppNav {
  static final tab = ValueNotifier<int>(0);
  static final selectedDriver = ValueNotifier<DriverInfo?>(null);
}

class MainShell extends StatelessWidget {
  final UserProfile profile;
  const MainShell({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<TripModel?>(
      stream: Db.activeTripStream(profile.uid),
      builder: (context, tripSnap) {
        final activeTrip = tripSnap.data;

        return ValueListenableBuilder<int>(
          valueListenable: AppNav.tab,
          builder: (context, index, _) => Scaffold(
            body: IndexedStack(
              index: index,
              children: [
                activeTrip != null
                    ? TripScreen(key: ValueKey(activeTrip.id), tripId: activeTrip.id)
                    : HomeTab(profile: profile),
                const TripsTab(),
                const PlansTab(),
                SafetyTab(profile: profile),
              ],
            ),
            bottomNavigationBar: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (activeTrip != null && index != 0)
                  Material(
                    color: AppColors.red,
                    child: InkWell(
                      onTap: () => AppNav.tab.value = 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          children: [
                            const Icon(Icons.directions_car, color: Colors.white, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                activeTrip.status == TripStatus.inProgress
                                    ? 'Trip in progress to ${activeTrip.drop.name}'
                                    : (activeTrip.status == TripStatus.onTheWay
                                        ? 'Driver on the way (PIN: ${activeTrip.pin})'
                                        : 'Finding driver for ${activeTrip.drop.name}'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'View',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 12),
                          ],
                        ),
                      ),
                    ),
                  ),
                NavigationBar(
                  selectedIndex: index,
                  height: 70,
                  backgroundColor: Colors.white,
                  surfaceTintColor: Colors.white,
                  indicatorColor: Colors.transparent,
                  onDestinationSelected: (i) => AppNav.tab.value = i,
                  destinations: [
                    NavigationDestination(
                      icon: Icon(activeTrip != null ? Icons.directions_car_outlined : Icons.home_outlined, size: 26),
                      selectedIcon: Icon(activeTrip != null ? Icons.directions_car_rounded : Icons.home_rounded, color: AppColors.navSelected, size: 26),
                      label: activeTrip != null ? 'Ride' : 'Home',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.access_time_rounded, size: 26),
                      selectedIcon: Icon(Icons.access_time_filled, color: AppColors.navSelected, size: 26),
                      label: 'Trips',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.calendar_today_outlined, size: 26),
                      selectedIcon: Icon(
                        Icons.calendar_today,
                        color: AppColors.navSelected,
                        size: 26,
                      ),
                      label: 'Plans',
                    ),
                    const NavigationDestination(
                      icon: Icon(Icons.verified_user_outlined, size: 26),
                      selectedIcon: Icon(Icons.verified_user, color: AppColors.navSelected, size: 26),
                      label: 'Safety',
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
