import 'package:flutter_test/flutter_test.dart';
import 'package:trip_trivia/app/data/models/listing_detail.dart';
import 'package:trip_trivia/app/data/services/listing_links.dart';

/// Shared listing links: reading the listing id out of a triptriva.com link,
/// and the share message coming from the API.
void main() {
  const id = '6650f1a2b3c4d5e6f7a8b9c0';

  test('the id is the part after the last dash of the last segment', () {
    expect(
      ListingLinks.listingIdFrom(
        Uri.parse('https://triptriva.com/stay/kumarakom-lake-resort-$id'),
      ),
      id,
    );
    expect(
      ListingLinks.listingIdFrom(
        Uri.parse('https://www.triptriva.com/houseboat/x-$id?src=whatsapp'),
      ),
      id,
    );
    // No slug at all still works.
    expect(
      ListingLinks.listingIdFrom(Uri.parse('https://triptriva.com/adventure/$id')),
      id,
    );
  });

  test('anything else is not a listing link', () {
    for (final link in [
      'https://triptriva.com/',
      'https://triptriva.com/stay/',
      'https://triptriva.com/blog/post-$id',
      'https://example.com/stay/x-$id',
      'https://triptriva.com/stay/x-not-an-id',
    ]) {
      expect(ListingLinks.listingIdFrom(Uri.parse(link)), isNull, reason: link);
    }
  });

  test('"Book now" links ask for the booking screen', () {
    final android = Uri.parse('https://triptriva.com/stay/lake-resort-$id?action=book');
    expect(ListingLinks.listingIdFrom(android), id);
    expect(ListingLinks.wantsBooking(android), isTrue);

    final iphone = Uri.parse('triptriva://listing/$id?action=book');
    expect(ListingLinks.listingIdFrom(iphone), id);
    expect(ListingLinks.wantsBooking(iphone), isTrue);

    // A plain shared link opens the detail page.
    expect(
      ListingLinks.wantsBooking(Uri.parse('https://triptriva.com/stay/x-$id')),
      isFalse,
    );
    // Other app-scheme links are ignored.
    expect(ListingLinks.listingIdFrom(Uri.parse('triptriva://other/$id')), isNull);
  });

  test('the app builds the same link as the server', () {
    // Same cases as the server's ShareLinkBuilder.
    expect(ListingLinks.slugify('Kumarakom Lake Resort'), 'kumarakom-lake-resort');
    expect(ListingLinks.slugify("Ravi's Café & Stay!"), 'ravi-s-cafe-stay');
    expect(ListingLinks.slugify('   '), '');
    expect(
      ListingLinks.linkFor(id: id, type: 'houseboat', title: 'My Boat'),
      'https://triptriva.com/houseboat/my-boat-$id',
    );
    // A link it builds is one it can open.
    final built = ListingLinks.linkFor(id: id, type: 'stay', title: 'my hotelssss');
    expect(ListingLinks.listingIdFrom(Uri.parse(built)), id);
    // Long names are cut at a word, within 60 characters.
    final long = ListingLinks.slugify('word ' * 30);
    expect(long.length, lessThanOrEqualTo(60));
    expect(long.endsWith('-'), isFalse);
  });

  test('listing details carry the share link and message', () {
    final detail = ListingDetail.fromJson({
      'id': id,
      'title': 'Lake Resort',
      'share': {
        'url': 'https://triptriva.com/stay/lake-resort-$id',
        'text': 'Check out Lake Resort in Kumarakom on Triptriva: '
            'https://triptriva.com/stay/lake-resort-$id',
      },
    });
    expect(detail.shareUrl, 'https://triptriva.com/stay/lake-resort-$id');
    expect(detail.shareText, endsWith(detail.shareUrl));
    // Kept when the page loads its extras.
    expect(detail.copyWith(reviewCount: 3).shareUrl, detail.shareUrl);
  });
}
