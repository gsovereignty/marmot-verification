// Generative group lifecycle, observability, terminality and presentation suppression model.
module lifecycle {
  import types.* from "./types"

  type LState = {
    lifecycle: int,
    candidate_kind: str,
    recovering_observable: bool,
    recovering_observed: bool,
    canonical_epoch: int,
    pending_commit: bool,
    terminal: bool,
    terminal_lifecycle: int,
    terminal_epoch: int,
    last_from: int,
    last_to: int,
    observed_edges: int -> Set[int],
    presented_rows: Set[int],
    row_attempts: int,
    suppressed_duplicates: int,
    last_present_duplicate: bool,
    last_present_added: bool
  }

  var s: LState

  pure def isLegalTransition(src: int, dst: int): bool =
    (src == Stable and (dst == PendingPublish or dst == Recovering)) or
    (src == PendingPublish and (dst == Merging or dst == Stable)) or
    (src == Merging and dst == Stable) or
    (src == Recovering and (dst == Stable or dst == Disbanded or dst == Reinitialized))

  pure def isTerminalLifecycle(l: int): bool =
    l == Disbanded or l == Reinitialized

  pure def addEdge(edges: int -> Set[int], src: int, dst: int): int -> Set[int] =
    if (edges.keys().contains(src)) edges.put(src, edges.get(src).union(Set(dst)))
    else edges.put(src, Set(dst))

  action init = all {
    s' = {
      lifecycle: Stable, candidate_kind: "", recovering_observable: false, recovering_observed: false,
      canonical_epoch: 1, pending_commit: false, terminal: false, terminal_lifecycle: 0, terminal_epoch: 0,
      last_from: -1, last_to: -1, observed_edges: Map(), presented_rows: Set(), row_attempts: 0,
      suppressed_duplicates: 0, last_present_duplicate: false, last_present_added: false
    }
  }

  action admitCandidate(kind: str): bool = {
    val nextLifecycle = Recovering
    all {
      s.lifecycle == Stable,
      not(s.terminal),
      not(s.pending_commit),
      kind == "fork" or kind == "disband" or kind == "reinit",
      nextLifecycle == Recovering,
      s' = s.with("last_from", Stable)
        .with("last_to", nextLifecycle)
        .with("observed_edges", addEdge(s.observed_edges, Stable, nextLifecycle))
        .with("lifecycle", nextLifecycle)
        .with("candidate_kind", kind)
        .with("recovering_observable", true)
        .with("recovering_observed", false)
        .with("last_present_duplicate", false)
        .with("last_present_added", false)
    }
  }

  action observeRecovering: bool = all {
    s.lifecycle == Recovering,
    s.recovering_observable,
    s' = s.with("recovering_observed", true)
      .with("last_present_duplicate", false)
      .with("last_present_added", false)
  }

  action selectContinue: bool = {
    val destination = Stable
    all {
      s.lifecycle == Recovering,
      s.recovering_observable,
      s' = s.with("last_from", Recovering)
        .with("last_to", destination)
        .with("observed_edges", addEdge(s.observed_edges, Recovering, destination))
        .with("lifecycle", destination)
        .with("recovering_observable", false)
        .with("candidate_kind", "")
        .with("last_present_duplicate", false)
        .with("last_present_added", false)
    }
  }

  action selectTerminal: bool = {
    val target = if (s.candidate_kind == "disband") Disbanded else Reinitialized
    all {
      s.lifecycle == Recovering,
      s.recovering_observable,
      s.candidate_kind == "disband" or s.candidate_kind == "reinit",
      target == Disbanded or target == Reinitialized,
      s' = s.with("last_from", Recovering)
        .with("last_to", target)
        .with("observed_edges", addEdge(s.observed_edges, Recovering, target))
        .with("lifecycle", target)
        .with("recovering_observable", false)
        .with("terminal", true)
        .with("terminal_lifecycle", target)
        .with("terminal_epoch", s.canonical_epoch)
        .with("candidate_kind", "")
        .with("last_present_duplicate", false)
        .with("last_present_added", false)
    }
  }

  action preparePublish: bool = all {
    s.lifecycle == Stable,
    not(s.terminal),
    s' = s.with("last_from", Stable)
      .with("last_to", PendingPublish)
      .with("observed_edges", addEdge(s.observed_edges, Stable, PendingPublish))
      .with("lifecycle", PendingPublish)
      .with("pending_commit", true)
      .with("last_present_duplicate", false)
      .with("last_present_added", false)
  }

  action confirmPublish: bool = all {
    s.lifecycle == PendingPublish,
    not(s.terminal),
    s.pending_commit,
    s' = s.with("last_from", PendingPublish)
      .with("last_to", Merging)
      .with("observed_edges", addEdge(s.observed_edges, PendingPublish, Merging))
      .with("lifecycle", Merging)
      .with("last_present_duplicate", false)
      .with("last_present_added", false)
  }

  action failPublish: bool = all {
    s.lifecycle == PendingPublish,
    not(s.terminal),
    s' = s.with("last_from", PendingPublish)
      .with("last_to", Stable)
      .with("observed_edges", addEdge(s.observed_edges, PendingPublish, Stable))
      .with("lifecycle", Stable)
      .with("pending_commit", false)
      .with("last_present_duplicate", false)
      .with("last_present_added", false)
  }

  action applyLocal: bool = all {
    s.lifecycle == Merging,
    not(s.terminal),
    s.pending_commit,
    s' = s.with("last_from", Merging)
      .with("last_to", Stable)
      .with("observed_edges", addEdge(s.observed_edges, Merging, Stable))
      .with("lifecycle", Stable)
      .with("pending_commit", false)
      .with("canonical_epoch", s.canonical_epoch + 1)
      .with("last_present_duplicate", false)
      .with("last_present_added", false)
  }

  action presentRow(rowId: int): bool = {
    val duplicate = s.presented_rows.contains(rowId)
    all {
      rowId >= 0,
      s' = s.with("last_present_duplicate", duplicate)
        .with("last_present_added", not(duplicate))
        .with("presented_rows", if (duplicate) s.presented_rows else s.presented_rows.union(Set(rowId)))
        .with("row_attempts", s.row_attempts + 1)
        .with("suppressed_duplicates", if (duplicate) s.suppressed_duplicates + 1 else s.suppressed_duplicates)
    }
  }

  action terminalNoop: bool = all {
    s.terminal,
    s' = s.with("last_from", s.lifecycle).with("last_to", s.lifecycle)
      .with("observed_edges", addEdge(s.observed_edges, s.lifecycle, s.lifecycle))
  }

  action step = any {
    admitCandidate("fork"), admitCandidate("disband"), admitCandidate("reinit"),
    observeRecovering, selectContinue, selectTerminal,
    preparePublish, confirmPublish, failPublish, applyLocal, terminalNoop
  }
}
