class Fair {
  final String name;
  final double latitude;
  final double longitude;
  final int points;

  const Fair({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.points,
  });
}

const List<Fair> availableFairs = [
  Fair(
    name: 'UTM Career',
    latitude: 1.5605,
    longitude: 103.6347,
    points: 10,
  ),
  Fair(
    name: 'Mid Valley JB',
    latitude: 1.5013,
    longitude: 103.7774,
    points: 15,
  ),
  Fair(
    name: 'Mid Valley KL',
    latitude: 3.1172,
    longitude: 101.6781,
    points: 20,
  ),
  Fair(
    name: 'Setia SPICE Penang',
    latitude: 5.3303,
    longitude: 100.2802,
    points: 12,
  ),
  Fair(
    name: 'MMU Melaka Career',
    latitude: 2.2495,
    longitude: 102.2761,
    points: 10,
  ),
   Fair(
    name: 'Southern College',
    latitude: 1.533600,
    longitude: 103.6819,
    points: 10,
  ),
];