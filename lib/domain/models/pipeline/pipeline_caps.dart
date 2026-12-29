/// Capabilities the PC advertises for Pipeline (proposed protocol; see
/// docs/PIPELINE_TERMINAL_INTEGRATION.md). Never guess support.
abstract final class PipelineCaps {
  static const read = 'pipeline_read_v1';
  static const review = 'pipeline_review_v1';
  static const control = 'pipeline_control_v1';
  static const interview = 'spec_v1';

  /// Flow diagrams read as shapes (`pipeline_diagram`).
  static const diagram = 'pipeline_diagram_v1';

  /// Archive a blueprint, empty its Kanban (`pipeline_archive`,
  /// `pipeline_cards_clear`).
  static const manage = 'pipeline_manage_v1';

  /// Every task with its story in the list of blueprints, and
  /// `pipeline_card_revise`.
  static const inbox = 'work_inbox_v1';

  /// What happened as lines (`pipeline_log`), and how the agents are set up
  /// on the PC in the list of blueprints.
  static const log = 'work_log_v1';
}
