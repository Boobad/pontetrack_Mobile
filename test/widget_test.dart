import 'package:flutter_test/flutter_test.dart';
import 'package:pontetrack_mobile/domain/models/auth_models.dart';

void main() {
  test('UserRole.fromApi maps backend roles accurately', () {
    expect(UserRole.fromApi('PROPRIETAIRE'), UserRole.proprietaire);
    expect(UserRole.fromApi('CHEF_ELEVAGE'), UserRole.chefElevage);
    expect(UserRole.fromApi('AGENT_TERRAIN'), UserRole.agentTerrain);
    expect(UserRole.fromApi('COMMERCIAL'), UserRole.commercial);
    expect(UserRole.fromApi('SUPER_ADMIN'), UserRole.superAdmin);
  });
}
