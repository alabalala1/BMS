import 'package:flutter_test/flutter_test.dart';
import 'package:my_erp_andriod/features/projects/models/project_model.dart';

void main() {
  test('Existing project rows without a budget remain readable', () {
    final project = ProjectModel.fromMap({'id': 'legacy', 'client_id': 'client', 'name': 'Legacy project'});
    expect(project.budget, isNull);
    expect(project.status, 'lead');
  });
  test('Budget and delivery dates survive a database round trip', () {
    final project = ProjectModel(id: 'new', clientId: 'client', name: 'New project', budget: 12500.50,
      timelineStartDate: '2026-12-01', timelineEndDate: '2026-12-31');
    final restored = ProjectModel.fromMap(project.toMap());
    expect(restored.budget, 12500.50);
    expect(restored.timelineStartDate, '2026-12-01');
    expect(restored.timelineEndDate, '2026-12-31');
  });
}
