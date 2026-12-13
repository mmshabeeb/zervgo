import 'models.dart';

/// Seed data for the mock backend. Partner ids / names / rates follow the UI
/// designs; coordinates are placed around Indiranagar, Bengaluru (the default
/// customer location).
const kHomeLat = 12.9784;
const kHomeLng = 77.6408;

const _allDays = {1, 2, 3, 4, 5, 6, 7};
const _monSat = {1, 2, 3, 4, 5, 6};
const _monFri = {1, 2, 3, 4, 5};

Partner _p(
  String id,
  String name,
  String cat,
  String skill,
  double rating,
  int reviews,
  int jobs,
  int years,
  double dLat,
  double dLng,
  int hourly,
  int daily, {
  int radius = 15,
  Set<int> days = _monSat,
  bool now = true,
  bool featured = false,
  String about = '',
  List<String> skills = const [],
  List<String> langs = const ['English', 'Hindi', 'Kannada'],
  bool suspended = false,
}) =>
    Partner(
      id: id,
      name: name,
      categoryId: cat,
      skillLabel: skill,
      rating: rating,
      reviewCount: reviews,
      jobs: jobs,
      years: years,
      lat: kHomeLat + dLat,
      lng: kHomeLng + dLng,
      radiusKm: radius,
      hourlyPaise: hourly * 100,
      halfDayPaise: (hourly * 3.2).round() * 100,
      dailyPaise: daily * 100,
      weeklyPaise: (daily * 5.4).round() * 100,
      about: about,
      skills: skills,
      languages: langs,
      workingDays: days,
      isAvailableNow: now,
      isFeatured: featured,
      city: 'Bengaluru',
      suspended: suspended,
    );

final List<Partner> kSeedPartners = [
  _p('p_suresh', 'Suresh Kumar', 'c_electrician', 'Electrician', 4.9, 280, 312, 8,
      .0090, .0040, 349, 2200,
      featured: true,
      about:
          'Specialist in wiring, switchboards, fans and fault finding. Punctual, tidy and explains the fault before starting work. Speaks Hindi, English and Kannada.',
      skills: ['Wiring', 'Switchboards', 'Fan fitting', 'Fault repair']),
  _p('p_mohammed', 'Mohammed Ali', 'c_plumber', 'Plumber', 4.8, 170, 198, 5,
      -.0100, .0120, 299, 1900,
      about:
          'Leak repair, tap and fixture fitting, bathroom and drainage work. Brings own tools and clears up after the job.',
      skills: ['Leak repair', 'Tap fitting', 'Drainage', 'Bathroom fixtures']),
  _p('p_ravi', 'Ravi Kumar', 'c_ac', 'AC technician', 4.9, 190, 205, 8, .0050,
      -.0080, 399, 2400,
      featured: true,
      about:
          'Specialist in split and window AC installation, gas refill and servicing. Punctual, tidy and explains the fault before starting work.',
      skills: ['AC servicing', 'Gas refill', 'Installation', 'Repair']),
  _p('p_meena', 'Meena Devi', 'c_cleaner', 'House cleaner', 4.9, 400, 440, 6,
      .0150, .0090, 199, 1500,
      featured: true,
      days: _allDays,
      about:
          'Deep cleaning for kitchens, bathrooms and living areas. Eco-friendly products on request.',
      skills: ['Deep cleaning', 'Kitchen', 'Bathroom', 'Sofa cleaning'],
      langs: ['Kannada', 'Hindi']),
  _p('p_anil', 'Anil Singh', 'c_driver', 'Driver', 4.7, 120, 160, 9, -.0060,
      -.0140, 249, 1700,
      about:
          'Experienced city and outstation driver with a clean record. Comfortable with manual and automatic cars.',
      skills: ['City driving', 'Outstation', 'Airport transfers']),
  _p('p_priya', 'Priya Rao', 'c_cook', 'Cook', 4.9, 240, 280, 7, .0120,
      -.0030, 299, 1900,
      days: _allDays,
      about:
          'North and South Indian home cooking. Can plan weekly menus and cook for parties up to 20 people.',
      skills: ['North Indian', 'South Indian', 'Party cooking', 'Meal prep']),
  _p('p_deepak', 'Deepak Nair', 'c_carpenter', 'Carpenter', 4.7, 90, 140, 11,
      -.0150, .0050, 349, 2300,
      about: 'Furniture repair, modular fittings, doors and wardrobes.',
      skills: ['Furniture repair', 'Wardrobes', 'Doors', 'Modular fitting']),
  _p('p_neha', 'Neha Sharma', 'c_beautician', 'Beautician', 4.8, 210, 260, 6,
      .0080, .0150, 449, 2900,
      now: false,
      days: _monSat,
      about: 'Facials, waxing, threading and bridal styling at home.',
      skills: ['Facial', 'Waxing', 'Hair styling', 'Bridal']),
  _p('p_karthik', 'Karthik S', 'c_electrician', 'Electrician', 4.6, 60, 88, 4,
      -.0040, -.0060, 329, 2100,
      about: 'Home wiring, MCB and inverter installation.',
      skills: ['Wiring', 'MCB', 'Inverter']),
  _p('p_irfan', 'Irfan Pasha', 'c_plumber', 'Plumber', 4.5, 45, 70, 3, .0030,
      .0210, 279, 1800,
      days: _monFri,
      about: 'Pipe and tap repair, water-tank cleaning.',
      skills: ['Pipe repair', 'Tap fitting']),
  _p('p_lakshmi', 'Lakshmi Iyer', 'c_tutor', 'Tutor', 4.9, 130, 150, 10, .0200,
      -.0100, 499, 3200,
      days: _monFri,
      about: 'Maths and Science for classes 6 to 10, CBSE and ICSE.',
      skills: ['Maths', 'Science', 'CBSE', 'ICSE']),
  _p('p_vikram', 'Vikram Rao', 'c_ac', 'AC technician', 4.4, 25, 45, 2, -.0180,
      .0180, 379, 2300,
      about: 'AC servicing and gas refill.',
      skills: ['AC servicing', 'Gas refill']),
  _p('p_farhan', 'Farhan Khan', 'c_painter', 'Painter', 4.6, 50, 75, 7, .0010,
      -.0200, 399, 2600,
      radius: 3,
      about: 'Interior and exterior painting, putty and polish.',
      skills: ['Interior', 'Exterior', 'Putty']),
  _p('p_old', 'Rajesh Bhat', 'c_electrician', 'Electrician', 4.2, 12, 20, 2,
      .0020, .0010, 299, 1900,
      suspended: true, about: 'Suspended.', skills: ['Wiring']),
];

/// Partners whose mock behaviour exercises the decline / expiry branches.
const kDecliningPartners = {'p_anil'};
const kSilentPartners = {'p_neha'};

List<Review> seedReviews(String partnerId) {
  final now = DateTime.now();
  return [
    Review(
        id: '${partnerId}_r1',
        author: 'Priya S.',
        rating: 5,
        text: 'Came on time, fixed the issue in 40 minutes. Very polite.',
        at: now.subtract(const Duration(days: 4)),
        hasPhotos: true,
        partnerReply: 'Thank you, Priya!'),
    Review(
        id: '${partnerId}_r2',
        author: 'Rahul N.',
        rating: 5,
        text: 'Clear pricing and the Service OTP made me feel safe.',
        at: now.subtract(const Duration(days: 9))),
    Review(
        id: '${partnerId}_r3',
        author: 'Kavya M.',
        rating: 4,
        text: 'Good work, arrived a little late but informed me in advance.',
        at: now.subtract(const Duration(days: 17))),
    Review(
        id: '${partnerId}_r4',
        author: 'Arjun D.',
        rating: 5,
        text: 'Neat and professional. Will book again.',
        at: now.subtract(const Duration(days: 25)),
        hasPhotos: true),
    Review(
        id: '${partnerId}_r5',
        author: 'Sneha P.',
        rating: 3,
        text: 'Work was fine but took longer than estimated.',
        at: now.subtract(const Duration(days: 40))),
  ];
}

/// Known places for the mock Places-autocomplete / reverse-geocoder.
class MockPlace {
  const MockPlace(this.name, this.area, this.pincode, this.lat, this.lng,
      {this.live = true});
  final String name;
  final String area;
  final String pincode;
  final double lat;
  final double lng;
  final bool live;
}

const kPlaces = <MockPlace>[
  MockPlace('Indiranagar', 'Bengaluru', '560038', 12.9784, 77.6408),
  MockPlace('Koramangala', 'Bengaluru', '560034', 12.9352, 77.6245),
  MockPlace('Marathahalli', 'Bengaluru', '560037', 12.9569, 77.7011),
  MockPlace('HSR Layout', 'Bengaluru', '560102', 12.9116, 77.6474),
  MockPlace('Whitefield', 'Bengaluru', '560066', 12.9698, 77.7500),
  MockPlace('Jayanagar', 'Bengaluru', '560041', 12.9308, 77.5838),
  MockPlace('MG Road', 'Bengaluru', '560001', 12.9756, 77.6068),
  MockPlace('Bandra West', 'Mumbai', '400050', 19.0596, 72.8295, live: false),
];
