import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:get/get.dart';

import '../../routes/app_pages.dart';
import '../providers/token_store.dart';

/// Shared listing links — `https://triptriva.com/stay/kumarakom-lake-resort-<id>`
/// (also `/houseboat/…` and `/adventure/…`). Tapped on a phone with the app,
/// Android App Links / iOS Universal Links open them here instead of the
/// browser, and this opens that listing.
///
/// A link that arrives before the app is ready (cold start), or while
/// signed out, is kept and opened by [openPending] once the user is in.
///
/// The share page's "Book now" adds `?action=book` (and on iPhone uses
/// `triptriva://listing/<id>?action=book`): those open the listing's booking
/// screen straight away instead of its detail page.
abstract final class ListingLinks {
  static const host = 'triptriva.com';
  static const types = ['stay', 'houseboat', 'adventure'];

  /// The app's own link scheme (share-web's APP_SCHEME).
  static const scheme = 'triptriva';

  static final _appLinks = AppLinks();
  static StreamSubscription<Uri>? _subscription;
  static ({String id, bool book})? _pending;
  static bool _appReady = false;

  /// The listing id in a share link, or null if it isn't one.
  ///
  /// The id is what counts: the last path segment's part after its last `-`
  /// (the slug before it is only for people), a 24-character hex id.
  static String? listingIdFrom(Uri uri) {
    // triptriva://listing/<id> — the iPhone "Book now" link.
    if (uri.scheme == scheme) {
      if (uri.host != 'listing' || uri.pathSegments.isEmpty) return null;
      final id = uri.pathSegments.first;
      return RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(id) ? id.toLowerCase() : null;
    }
    final hostOk = uri.host == host || uri.host == 'www.$host';
    if (!hostOk || uri.pathSegments.length < 2) return null;
    if (!types.contains(uri.pathSegments.first)) return null;
    final last = uri.pathSegments.last;
    final id = last.substring(last.lastIndexOf('-') + 1);
    return RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(id) ? id.toLowerCase() : null;
  }

  /// Whether the link asks for the booking screen ("Book now").
  static bool wantsBooking(Uri uri) => uri.queryParameters['action'] == 'book';

  static ({String id, bool book})? _target(Uri uri) {
    final id = listingIdFrom(uri);
    return id == null ? null : (id: id, book: wantsBooking(uri));
  }

  /// The public link for a listing, built the same way as the server's
  /// ShareLinkBuilder — for when the API response doesn't carry `share`.
  static String linkFor({
    required String id,
    required String type,
    required String title,
  }) {
    final kind = types.contains(type) ? type : 'stay';
    final slug = slugify(title);
    return 'https://$host/$kind/${slug.isEmpty ? '' : '$slug-'}$id';
  }

  /// Lowercase ASCII words joined by hyphens, at most 60 characters, cut at
  /// a word — the rule in ShareLinkBuilder.Slugify and share-web's
  /// slugify(). A mismatch still works, it just costs a redirect.
  static String slugify(String title) {
    const maxLength = 60;
    final words = RegExp('[a-z0-9]+')
        .allMatches(_stripAccents(title.toLowerCase()))
        .map((m) => m.group(0)!)
        .toList();
    final slug = StringBuffer();
    for (final word in words) {
      final extra = slug.isEmpty ? word.length : word.length + 1;
      if (slug.length + extra > maxLength) break;
      if (slug.isNotEmpty) slug.write('-');
      slug.write(word);
    }
    if (slug.isEmpty && words.isNotEmpty) {
      final first = words.first;
      return first.substring(0, first.length < maxLength ? first.length : maxLength);
    }
    return slug.toString();
  }

  static String _stripAccents(String text) {
    const from = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
    const to = 'aaaaaaceeeeiiiinooooouuuuyy';
    final out = StringBuffer();
    for (final char in text.split('')) {
      final i = from.indexOf(char);
      out.write(i < 0 ? char : to[i]);
    }
    return out.toString();
  }

  /// Called once from main(): the link that launched the app, then any
  /// that arrive while it runs.
  static Future<void> init() async {
    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null) _pending = _target(initial);
    } catch (error) {
      Get.log('Reading the launch link failed: $error');
    }
    _subscription ??= _appLinks.uriLinkStream.listen((uri) {
      final target = _target(uri);
      if (target == null) return;
      _pending = target;
      if (_appReady) openPending();
    });
  }

  /// Opens the kept link, if any and the user is signed in. Called once the
  /// first screen after sign-in (or session restore) is showing.
  static void openPending() {
    _appReady = true;
    final target = _pending;
    if (target == null) return;
    if (!Get.isRegistered<TokenStore>() || !Get.find<TokenStore>().isLoggedIn) {
      return; // Kept: opened after sign-in.
    }
    _pending = null;
    Get.toNamed(
      Routes.LISTING_DETAIL,
      arguments: {'id': target.id, 'book': target.book},
    );
  }
}
