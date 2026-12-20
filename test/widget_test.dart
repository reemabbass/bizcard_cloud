import 'package:bizcard_cloud/biz_card.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('BizCard.toMap returns the four card fields without the document ID', () {
    const card = BizCard(
      id: 'card-123',
      name: 'Dana Levi',
      job: 'Designer',
      phone: '0501234567',
      site: 'https://example.com',
    );

    expect(card.toMap(), {
      'name': 'Dana Levi',
      'job': 'Designer',
      'phone': '0501234567',
      'site': 'https://example.com',
    });
  });
}
