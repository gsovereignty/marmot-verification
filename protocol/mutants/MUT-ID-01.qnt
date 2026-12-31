// SUPERSEDED — legacy S3 mutant model; not read by verify_all.py (see decisions/ADR-010-supersede-legacy-artifacts.md).
// Marmot S3 — account identity, leaf binding, credential proof, and sender authentication.
module identity {
  var leafAccount: int
  var leafKey: int
  var proofPresent: bool
  var proofValid: bool
  var proofAccount: int
  var proofLeafKey: int
  var leafAccepted: bool
  var senderAccount: int
  var senderLeafKey: int
  var senderAuthenticated: bool
  var messageAccepted: bool
  var outcome: int // 0 none,1 leaf accepted,2 leaf rejected,3 message accepted,4 message rejected

  action init = all {
    leafAccount' = 1,
    leafKey' = 10,
    proofPresent' = true,
    proofValid' = true,
    proofAccount' = 1,
    proofLeafKey' = 10,
    leafAccepted' = false,
    senderAccount' = 1,
    senderLeafKey' = 10,
    senderAuthenticated' = true,
    messageAccepted' = false,
    outcome' = 0,
  }

  action acceptValidLeaf = all {
    proofPresent,
    proofValid,
    proofAccount == leafAccount,
    proofLeafKey == leafKey,
    not(leafAccepted),
    leafAccepted' = true,
    outcome' = 1,
    leafAccount' = leafAccount,
    leafKey' = leafKey,
    proofPresent' = proofPresent,
    proofValid' = proofValid,
    proofAccount' = proofAccount,
    proofLeafKey' = proofLeafKey,
    senderAccount' = senderAccount,
    senderLeafKey' = senderLeafKey,
    senderAuthenticated' = senderAuthenticated,
    messageAccepted' = messageAccepted,
  }

  action rejectMismatchedLeafProof = all {
    not(proofPresent) or not(proofValid) or proofAccount != leafAccount or proofLeafKey != leafKey,
    not(leafAccepted),
    leafAccepted' = leafAccepted,
    outcome' = 2,
    leafAccount' = leafAccount,
    leafKey' = leafKey,
    proofPresent' = proofPresent,
    proofValid' = proofValid,
    proofAccount' = proofAccount,
    proofLeafKey' = proofLeafKey,
    senderAccount' = senderAccount,
    senderLeafKey' = senderLeafKey,
    senderAuthenticated' = senderAuthenticated,
    messageAccepted' = messageAccepted,
  }

  action acceptAuthenticatedMessage = all {
    leafAccepted,
    not(messageAccepted),
    senderAuthenticated,
    senderAccount == leafAccount,
    true,
    messageAccepted' = true,
    outcome' = 3,
    leafAccount' = leafAccount,
    leafKey' = leafKey,
    proofPresent' = proofPresent,
    proofValid' = proofValid,
    proofAccount' = proofAccount,
    proofLeafKey' = proofLeafKey,
    leafAccepted' = leafAccepted,
    senderAccount' = senderAccount,
    senderLeafKey' = senderLeafKey,
    senderAuthenticated' = senderAuthenticated,
  }

  action rejectForgedSender = all {
    not(leafAccepted and senderAuthenticated and senderAccount == leafAccount and senderLeafKey == leafKey),
    not(messageAccepted),
    messageAccepted' = messageAccepted,
    outcome' = 4,
    leafAccount' = leafAccount,
    leafKey' = leafKey,
    proofPresent' = proofPresent,
    proofValid' = proofValid,
    proofAccount' = proofAccount,
    proofLeafKey' = proofLeafKey,
    leafAccepted' = leafAccepted,
    senderAccount' = senderAccount,
    senderLeafKey' = senderLeafKey,
    senderAuthenticated' = senderAuthenticated,
  }

  action setBadProof = all {
    not(leafAccepted),
    proofValid' = false,
    leafAccepted' = leafAccepted,
    messageAccepted' = messageAccepted,
    outcome' = 0,
    leafAccount' = leafAccount,
    leafKey' = leafKey,
    proofPresent' = proofPresent,
    proofAccount' = proofAccount,
    proofLeafKey' = proofLeafKey,
    senderAccount' = senderAccount,
    senderLeafKey' = senderLeafKey,
    senderAuthenticated' = senderAuthenticated,
  }

  action setWrongProofKey = all {
    not(leafAccepted),
    proofLeafKey' = 11,
    leafAccepted' = leafAccepted,
    messageAccepted' = messageAccepted,
    outcome' = 0,
    leafAccount' = leafAccount,
    leafKey' = leafKey,
    proofPresent' = proofPresent,
    proofValid' = proofValid,
    proofAccount' = proofAccount,
    senderAccount' = senderAccount,
    senderLeafKey' = senderLeafKey,
    senderAuthenticated' = senderAuthenticated,
  }

  action setForgedSender = all {
    not(messageAccepted),
    senderLeafKey' = 12,
    leafAccepted' = leafAccepted,
    messageAccepted' = messageAccepted,
    outcome' = 0,
    leafAccount' = leafAccount,
    leafKey' = leafKey,
    proofPresent' = proofPresent,
    proofValid' = proofValid,
    proofAccount' = proofAccount,
    proofLeafKey' = proofLeafKey,
    senderAccount' = senderAccount,
    senderAuthenticated' = senderAuthenticated,
  }

  action step = any {
    acceptValidLeaf, rejectMismatchedLeafProof, acceptAuthenticatedMessage,
    rejectForgedSender, setBadProof, setWrongProofKey, setForgedSender,
  }

  val AcceptedLeafIsBound = (leafAccepted implies
    (proofPresent and proofValid and proofAccount == leafAccount and proofLeafKey == leafKey))
  val AcceptedMessageHasAuthenticatedSender = (messageAccepted implies
    (leafAccepted and senderAuthenticated and senderAccount == leafAccount and senderLeafKey == leafKey))
  val NoMessageWithoutLeaf = (messageAccepted implies leafAccepted)
  val AllInvariants = all {
    AcceptedLeafIsBound,
    AcceptedMessageHasAuthenticatedSender,
    NoMessageWithoutLeaf,
  }

  run WitnessValidLeaf = init.then(acceptValidLeaf).expect(leafAccepted)
  run WitnessRejectBadProof = init.then(setBadProof).then(rejectMismatchedLeafProof)
    .expect(not(leafAccepted) and outcome == 2)
  run WitnessRejectWrongKey = init.then(setWrongProofKey).then(rejectMismatchedLeafProof)
    .expect(not(leafAccepted) and outcome == 2)
  run WitnessValidMessage = init.then(acceptValidLeaf).then(acceptAuthenticatedMessage)
    .expect(messageAccepted and outcome == 3)
  run WitnessForgedSenderRejected = init.then(acceptValidLeaf).then(setForgedSender).then(rejectForgedSender)
    .expect(not(messageAccepted) and outcome == 4)
}