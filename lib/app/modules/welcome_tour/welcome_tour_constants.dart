import 'package:flutter/material.dart';

import '../../data/services/app_mode.dart';

/// One page of the welcome tour: a piece of why TripTriva exists.
class TourSlide {
  const TourSlide({
    required this.illustration,
    required this.eyebrow,
    required this.title,
    required this.highlight,
    required this.body,
    required this.colors,
  });

  /// White line art from `assets/splash/`.
  final String illustration;

  /// Small label above the title.
  final String eyebrow;

  /// First line of the headline, in ink.
  final String title;

  /// Second line of the headline, painted in the slide's gradient.
  final String highlight;

  final String body;

  /// The slide's two gradient colours: backdrop, headline and button.
  final (Color, Color) colors;
}

abstract final class _Art {
  static const pin = 'assets/splash/layer_pin.svg';
  static const boat = 'assets/splash/layer_boat.svg';
  static const compass = 'assets/splash/layer_compass.svg';
  static const paraglider = 'assets/splash/layer_paraglider.svg';
  static const tent = 'assets/splash/layer_tent.svg';
}

abstract final class _Hues {
  static const brand = (Color(0xFF1F7A63), Color(0xFF2D9CDB));
  static const lagoon = (Color(0xFF0F5257), Color(0xFF1F9E89));
  static const indigo = (Color(0xFF234E8C), Color(0xFF2D9CDB));
  static const sunset = (Color(0xFFC2553A), Color(0xFFE9A23B));
  static const forest = (Color(0xFF004D3C), Color(0xFF3BA67E));
}

abstract final class TourStrings {
  static const skip = 'Skip';
  static const next = 'Next';
  static const travellerDone = 'Start exploring';
  static const partnerDone = "Let's get started";

  static String doneFor(AppSide side) =>
      side == AppSide.partner ? partnerDone : travellerDone;
}

/// The purpose of the app, told as a short story — from the mission,
/// vision and promise on the About page. Deliberately no feature lists.
abstract final class TourSlides {
  static List<TourSlide> forSide(AppSide side) =>
      side == AppSide.partner ? partner : traveller;

  static const traveller = [
    TourSlide(
      illustration: _Art.pin,
      eyebrow: 'WHY WE EXIST',
      title: 'Every place has',
      highlight: 'a story to live',
      body:
          'TripTriva was made so you can experience a destination the way '
          'the people who live there do, not just pass through it.',
      colors: _Hues.brand,
    ),
    TourSlide(
      illustration: _Art.boat,
      eyebrow: 'AUTHENTIC TRAVEL',
      title: 'Moments that feel',
      highlight: 'real, not rehearsed',
      body:
          'A houseboat drifting at dusk. A hillside at sunrise. A story '
          'shared by a local host. These are the memories we believe '
          'travel is for.',
      colors: _Hues.lagoon,
    ),
    TourSlide(
      illustration: _Art.compass,
      eyebrow: 'LOCAL FIRST',
      title: 'Your journey lifts',
      highlight: 'a local community',
      body:
          'Behind every experience is a small local business. Every trip '
          'you take helps keep local tourism alive and thriving.',
      colors: _Hues.indigo,
    ),
    TourSlide(
      illustration: _Art.paraglider,
      eyebrow: 'OUR MISSION',
      title: 'Discovery should be',
      highlight: 'open to everyone',
      body:
          'We want finding authentic travel experiences to be simple, '
          'convenient and within reach for everyone, however you like to '
          'travel.',
      colors: _Hues.sunset,
    ),
    TourSlide(
      illustration: _Art.tent,
      eyebrow: 'OUR PROMISE',
      title: 'Your journey.',
      highlight: 'Your story.',
      body:
          'We bring travellers and local experiences closer together, so '
          'you can discover more, experience more and enjoy more of India.',
      colors: _Hues.forest,
    ),
  ];

  static const partner = [
    TourSlide(
      illustration: _Art.pin,
      eyebrow: 'WHY WE EXIST',
      title: 'Every local experience',
      highlight: 'deserves to be found',
      body:
          'TripTriva was made to bring what you have built in front of the '
          'travellers who are looking for it.',
      colors: _Hues.brand,
    ),
    TourSlide(
      illustration: _Art.boat,
      eyebrow: 'LOCAL FIRST',
      title: 'Built for the people',
      highlight: 'who make places special',
      body:
          'Houseboat owners, guides, adventure hosts and homestays: the '
          'small businesses at the heart of every destination.',
      colors: _Hues.lagoon,
    ),
    TourSlide(
      illustration: _Art.compass,
      eyebrow: 'OUR MISSION',
      title: 'Local tourism,',
      highlight: 'seen by the world',
      body:
          'We exist to make local tourism businesses more visible and more '
          'accessible in a world that now plans its travel online.',
      colors: _Hues.indigo,
    ),
    TourSlide(
      illustration: _Art.paraglider,
      eyebrow: 'TOGETHER',
      title: 'When travellers find you,',
      highlight: 'everyone wins',
      body:
          'Travellers find authentic experiences, your business grows, and '
          'your place gets the visitors it deserves.',
      colors: _Hues.sunset,
    ),
    TourSlide(
      illustration: _Art.tent,
      eyebrow: 'OUR VISION',
      title: "Growing India's",
      highlight: 'local tourism, together',
      body:
          "We're building India's home for local tourism experiences, "
          'connecting travellers with small businesses across the country.',
      colors: _Hues.forest,
    ),
  ];
}

abstract final class TourStyle {
  static const font = 'Poppins';
  static const ink = Color(0xFF14201C);
  static const body = Color(0xFF5B635F);

  static const eyebrow = TextStyle(
    fontFamily: font,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 2.2,
  );
  static const title = TextStyle(
    fontFamily: font,
    fontSize: 27,
    fontWeight: FontWeight.w700,
    height: 1.18,
    letterSpacing: -0.6,
    color: ink,
  );
  static const text = TextStyle(
    fontFamily: font,
    fontSize: 15,
    fontWeight: FontWeight.w300,
    height: 1.6,
    color: body,
  );
  static const counter = TextStyle(
    fontFamily: font,
    fontSize: 13,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.5,
    color: ink,
  );
  static const skip = TextStyle(
    fontFamily: font,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );
  static const button = TextStyle(
    fontFamily: font,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: Colors.white,
  );
}
