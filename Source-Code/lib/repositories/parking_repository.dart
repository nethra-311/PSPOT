import 'package:latlong2/latlong.dart';

import '../models/parking_location.dart';

/// Contract for providing parking locations displayed on the map.
abstract interface class ParkingRepository {
  LatLng get defaultCenter;
  List<ParkingLocation> getLocations();
}

/// Geographically accurate demo parking locations around Coimbatore, Tamil Nadu.
class DemoParkingRepository implements ParkingRepository {
  const DemoParkingRepository();

  static const LatLng coimbatoreCenter = LatLng(11.0102, 76.9689);

  static const List<ParkingLocation> _locations = [
    ParkingLocation(
      id: 'cbe-gandhipuram',
      name: 'Gandhipuram Town Hall Lot',
      area: 'Gandhipuram',
      address: 'Cross Cut Rd, Gandhipuram, Coimbatore',
      latitude: 11.0183,
      longitude: 76.9674,
      totalSlots: 120,
      availableSlots: 38,
      hourlyRateInr: 30,
      isCovered: true,
      hasEvCharging: true,
    ),
    ParkingLocation(
      id: 'cbe-rs-puram',
      name: 'RS Puram DB Road Plaza',
      area: 'RS Puram',
      address: 'Diwan Bahadur Rd, RS Puram, Coimbatore',
      latitude: 11.0085,
      longitude: 76.9513,
      totalSlots: 80,
      availableSlots: 12,
      hourlyRateInr: 40,
      isCovered: true,
    ),
    ParkingLocation(
      id: 'cbe-brookefields',
      name: 'Brookefields Mall Parking',
      area: 'Brookebond Rd',
      address: 'Dr Krishnasamy Mudaliar Rd, Coimbatore',
      latitude: 11.0089,
      longitude: 76.9597,
      totalSlots: 250,
      availableSlots: 74,
      hourlyRateInr: 35,
      isCovered: true,
      hasEvCharging: true,
    ),
    ParkingLocation(
      id: 'cbe-junction',
      name: 'Coimbatore Junction Bay',
      area: 'Railway Station',
      address: 'State Bank Rd, Gopalapuram, Coimbatore',
      latitude: 10.9974,
      longitude: 76.9668,
      totalSlots: 140,
      availableSlots: 0,
      hourlyRateInr: 25,
    ),
    ParkingLocation(
      id: 'cbe-race-course',
      name: 'Race Course Walkers Lot',
      area: 'Race Course',
      address: 'Race Course Rd, Coimbatore',
      latitude: 10.9999,
      longitude: 76.9765,
      totalSlots: 60,
      availableSlots: 22,
      hourlyRateInr: 20,
    ),
    ParkingLocation(
      id: 'cbe-peelamedu',
      name: 'Peelamedu Hopes Parking',
      area: 'Peelamedu',
      address: 'Avinashi Rd, Hopes College, Coimbatore',
      latitude: 11.0283,
      longitude: 77.0128,
      totalSlots: 95,
      availableSlots: 41,
      hourlyRateInr: 30,
      isCovered: true,
      hasEvCharging: true,
    ),
    ParkingLocation(
      id: 'cbe-ukkadam',
      name: 'Ukkadam Bus Stand Lot',
      area: 'Ukkadam',
      address: 'Sungam Bypass Rd, Ukkadam, Coimbatore',
      latitude: 10.9912,
      longitude: 76.9616,
      totalSlots: 110,
      availableSlots: 9,
      hourlyRateInr: 20,
    ),
    ParkingLocation(
      id: 'cbe-singanallur',
      name: 'Singanallur Transit Park',
      area: 'Singanallur',
      address: 'Trichy Rd, Singanallur, Coimbatore',
      latitude: 11.0018,
      longitude: 77.0281,
      totalSlots: 85,
      availableSlots: 33,
      hourlyRateInr: 20,
      hasEvCharging: true,
    ),
  ];

  @override
  LatLng get defaultCenter => coimbatoreCenter;

  @override
  List<ParkingLocation> getLocations() => _locations;
}
