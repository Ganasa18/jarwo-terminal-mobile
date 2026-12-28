

class TerminalChunk {
  const TerminalChunk(this.id, this.data, {this.snapshot = false});
  final String id, data;
  final bool snapshot;
}
