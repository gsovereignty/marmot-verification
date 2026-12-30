//! Temporary evaluation probe: missing-parent child commit terminalization.
#![allow(clippy::disallowed_methods)]

#[path = "support/mod.rs"]
mod support;

use cgka_engine::openmls_projection::project_mls_message;
use cgka_engine::{
    Engine, EngineBuilder, ManualConvergenceClock,
};
use cgka_traits::engine::{
    CgkaEngine, GroupEvent, KeyPackage, SendIntent, SendResult,
};
use cgka_traits::engine_state::PendingStateRef;
use cgka_traits::message::MessageState;
use cgka_traits::storage::{MessageStorage, StorageProvider};
use cgka_traits::transport::{TransportEnvelope, TransportMessage};
use cgka_traits::types::{EpochId, GroupId, MemberId, MessageId};
use cgka_traits::ingest::IngestOutcome;
use support::raw_inbox::join_raw;
use support::{
    MockPeeler, create_with_welcomes, proof_signer, route, selfremove_registry, welcome_for,
};
use storage_sqlite::SqliteAccountStorage;

fn client_builder(id: &[u8], storage: SqliteAccountStorage) -> EngineBuilder<SqliteAccountStorage> {
    EngineBuilder::new(storage)
        .legacy_compatibility_profile()
        .identity(support::pad32(id))
        .account_identity_proof_signer(proof_signer(id))
        .feature_registry(selfremove_registry())
}

fn client(id: &[u8]) -> Engine<SqliteAccountStorage> {
    client_builder(id, SqliteAccountStorage::in_memory_for_test().unwrap())
        .peeler(Box::new(MockPeeler::DEFAULT))
        .build()
        .unwrap()
}

fn client_and_storage(id: &[u8]) -> (Engine<SqliteAccountStorage>, SqliteAccountStorage) {
    let storage = SqliteAccountStorage::in_memory_for_test().unwrap();
    let engine = client_builder(id, storage.clone())
        .peeler(Box::new(MockPeeler::DEFAULT))
        .build()
        .unwrap();
    (engine, storage)
}

fn joined_group(
    name: &str,
    initial_admins: Vec<MemberId>,
    creator: &mut Engine<SqliteAccountStorage>,
    members: &mut [(&mut Engine<SqliteAccountStorage>, &[u8])],
) -> GroupId {
    let packages: Vec<KeyPackage> = members
        .iter_mut()
        .map(|(member, _)| member.fresh_key_package().unwrap())
        .collect();
    let (group_id, mut welcomes) = create_with_welcomes(creator, name, packages, initial_admins);
    for (member, label) in members {
        let welcome = welcome_for(&welcomes, label);
        let pos = welcomes
            .iter()
            .position(|w| {
                matches!(
                    &w.envelope,
                    TransportEnvelope::Welcome { recipient }
                        if *recipient == MemberId::new(support::pad32(label))
                )
            })
            .unwrap();
        welcomes.swap_remove(pos);
        join_raw(*member, welcome).unwrap();
    }
    group_id
}

fn stage_invite(
    sender: &mut Engine<SqliteAccountStorage>,
    group_id: &GroupId,
    package: KeyPackage,
) -> (TransportMessage, PendingStateRef) {
    let result = sender
        .send(SendIntent::Invite {
            group_id: group_id.clone(),
            key_packages: vec![package],
            initial_admins: vec![],
        })
        .unwrap();
    match result {
        SendResult::GroupEvolution { msg, pending, .. } => (route(msg, group_id), pending),
        other => panic!("expected GroupEvolution, got {other:?}"),
    }
}

fn confirmed_invite(
    sender: &mut Engine<SqliteAccountStorage>,
    group_id: &GroupId,
    invitee: &mut Engine<SqliteAccountStorage>,
) -> TransportMessage {
    let (commit, pending) = stage_invite(sender, group_id, invitee.fresh_key_package().unwrap());
    sender.confirm_published(pending).unwrap();
    commit
}

fn content_id(message: &TransportMessage) -> MessageId {
    use sha2::{Digest, Sha256};
    MessageId::new(Sha256::digest(&message.payload).to_vec())
}

fn state_of(storage: &SqliteAccountStorage, message: &TransportMessage) -> MessageState {
    let id = content_id(message);
    storage
        .get_message(&id)
        .map(|r| r.state)
        .unwrap_or_else(|e| panic!("message row missing: {e:?}"))
}

#[test]
fn missing_parent_child_commit_is_terminalized_instead_of_deferred() {
    let mut alice = client(b"alice-eval-mp");
    let mut bob = client(b"bob-eval-mp");
    let (mut carol, carol_storage) = client_and_storage(b"carol-eval-mp");
    let mut david = client(b"david-eval-mp");
    let mut eve = client(b"eve-eval-mp");
    let mut frank = client(b"frank-eval-mp");

    let group_id = joined_group(
        "eval-parent-child",
        vec![bob.self_id()],
        &mut alice,
        &mut [(&mut bob, b"bob-eval-mp"), (&mut carol, b"carol-eval-mp")],
    );
    assert_eq!(alice.epoch(&group_id).unwrap(), EpochId(1));

    // A0: Alice's source-epoch-1 commit (invites David).
    let a0 = confirmed_invite(&mut alice, &group_id, &mut david);
    // B0: Bob's competing source-epoch-1 commit (invites Eve).
    let b0 = confirmed_invite(&mut bob, &group_id, &mut eve);
    // B1: Bob's source-epoch-2 child of B0 (invites Frank).
    let b1 = confirmed_invite(&mut bob, &group_id, &mut frank);
    assert_eq!(
        project_mls_message(&a0.payload).unwrap().source_epoch,
        Some(1)
    );
    assert_eq!(
        project_mls_message(&b0.payload).unwrap().source_epoch,
        Some(1)
    );
    assert_eq!(
        project_mls_message(&b1.payload).unwrap().source_epoch,
        Some(2)
    );

    // Carol receives A0 and B1, but NOT B0.
    carol
        .buffer_openmls_convergence_message_at(&group_id, a0.clone(), 1_000)
        .expect("buffer A0");
    carol
        .buffer_openmls_convergence_message_at(&group_id, b1.clone(), 1_000)
        .expect("buffer B1 without B0");
    let first = carol
        .converge_stored_openmls_messages_at(&group_id, 1_000_000)
        .expect("first converge");
    println!("FIRST status={:?} epoch={:?}", first.convergence_status, carol.epoch(&group_id));
    println!("FIRST accepted_commits={:?}", first.accepted_commits);
    println!("FIRST deferred={:?}", first.deferred_messages);
    println!("FIRST dropped={:?}", first.dropped_messages);
    println!("FIRST b1 state={:?}", state_of(&carol_storage, &b1));
    println!("B0 id={}", hex::encode(content_id(&b0).as_slice()));
    println!("B1 id={}", hex::encode(content_id(&b1).as_slice()));
    println!("A0 id={}", hex::encode(content_id(&a0).as_slice()));

    // Now the missing parent B0 arrives.
    let ingest_b0 = carol.ingest(b0.clone());
    println!("INGEST B0 outcome={ingest_b0:?}");
    let second = carol
        .converge_stored_openmls_messages_at(&group_id, 2_000_000)
        .expect("second converge");
    println!("SECOND status={:?} epoch={:?}", second.convergence_status, carol.epoch(&group_id));
    println!("SECOND accepted_commits={:?}", second.accepted_commits);
    println!("SECOND deferred={:?}", second.deferred_messages);
    println!("SECOND dropped={:?}", second.dropped_messages);
    println!("SECOND b1 state={:?}", state_of(&carol_storage, &b1));
    let members = carol.members(&group_id).unwrap();
    println!("SECOND members={:?}", members.iter().map(|m| hex::encode(m.id.as_slice())).collect::<Vec<_>>());
}

#[test]
fn arrival_order_changes_final_branch_for_same_input_set() {
    let mut alice = client(b"alice-order");
    let mut bob = client(b"bob-order");
    let (mut carol_early, early_storage) = client_and_storage(b"carol-early");
    let (mut carol_late, late_storage) = client_and_storage(b"carol-late");
    let mut david = client(b"david-order");
    let mut eve = client(b"eve-order");
    let mut frank = client(b"frank-order");

    let group_id = joined_group(
        "eval-arrival-order",
        vec![bob.self_id()],
        &mut alice,
        &mut [
            (&mut bob, b"bob-order"),
            (&mut carol_early, b"carol-early"),
            (&mut carol_late, b"carol-late"),
        ],
    );
    let a0 = confirmed_invite(&mut alice, &group_id, &mut david);
    let b0 = confirmed_invite(&mut bob, &group_id, &mut eve);
    let b1 = confirmed_invite(&mut bob, &group_id, &mut frank);

    // Order 1: parent B0 present before child B1.
    for msg in [a0.clone(), b0.clone()] {
        carol_early
            .buffer_openmls_convergence_message_at(&group_id, msg, 1_000)
            .unwrap();
    }
    let first_early = carol_early
        .converge_stored_openmls_messages_at(&group_id, 1_000_000)
        .unwrap();
    carol_early
        .buffer_openmls_convergence_message_at(&group_id, b1.clone(), 1_500)
        .unwrap();
    let second_early = carol_early
        .converge_stored_openmls_messages_at(&group_id, 2_000_000)
        .unwrap();
    println!("EARLY first accepted={:?} deferred={:?} epoch={:?}", first_early.accepted_commits, first_early.deferred_messages, carol_early.epoch(&group_id));
    println!("EARLY second accepted={:?} deferred={:?} dropped={:?} epoch={:?}", second_early.accepted_commits, second_early.deferred_messages, second_early.dropped_messages, carol_early.epoch(&group_id));
    println!("EARLY states a0={:?} b0={:?} b1={:?}", state_of(&early_storage, &a0), state_of(&early_storage, &b0), state_of(&early_storage, &b1));
    println!("EARLY members={:?}", carol_early.members(&group_id).unwrap().iter().map(|m| hex::encode(m.id.as_slice())).collect::<Vec<_>>());

    // Order 2: child B1 arrives before parent B0.
    for msg in [a0.clone(), b1.clone()] {
        carol_late
            .buffer_openmls_convergence_message_at(&group_id, msg, 1_000)
            .unwrap();
    }
    let first_late = carol_late
        .converge_stored_openmls_messages_at(&group_id, 1_000_000)
        .unwrap();
    carol_late
        .buffer_openmls_convergence_message_at(&group_id, b0.clone(), 1_500)
        .unwrap();
    let second_late = carol_late
        .converge_stored_openmls_messages_at(&group_id, 2_000_000)
        .unwrap();
    println!("LATE first accepted={:?} dropped={:?} epoch={:?}", first_late.accepted_commits, first_late.dropped_messages, carol_late.epoch(&group_id));
    println!("LATE second accepted={:?} deferred={:?} dropped={:?} epoch={:?}", second_late.accepted_commits, second_late.deferred_messages, second_late.dropped_messages, carol_late.epoch(&group_id));
    println!("LATE states a0={:?} b0={:?} b1={:?}", state_of(&late_storage, &a0), state_of(&late_storage, &b0), state_of(&late_storage, &b1));
    println!("LATE members={:?}", carol_late.members(&group_id).unwrap().iter().map(|m| hex::encode(m.id.as_slice())).collect::<Vec<_>>());
}

#[test]
fn child_after_canonical_parent_applied_is_terminalized() {
    let mut alice = client(b"alice-after");
    let mut bob = client(b"bob-after");
    let (mut carol, carol_storage) = client_and_storage(b"carol-after");
    let mut david = client(b"david-after");
    let mut eve = client(b"eve-after");
    let mut frank = client(b"frank-after");

    let group_id = joined_group(
        "eval-child-after-parent-branch",
        vec![bob.self_id()],
        &mut alice,
        &mut [(&mut bob, b"bob-after"), (&mut carol, b"carol-after")],
    );
    let a0 = confirmed_invite(&mut alice, &group_id, &mut david);
    let b0 = confirmed_invite(&mut bob, &group_id, &mut eve);
    let b1 = confirmed_invite(&mut bob, &group_id, &mut frank);

    // Carol applies A0 first (canonical epoch 2 on branch A).
    carol.buffer_openmls_convergence_message_at(&group_id, a0.clone(), 1_000).unwrap();
    let first = carol.converge_stored_openmls_messages_at(&group_id, 1_000_000).unwrap();
    println!("AFTER first accepted={:?} epoch={:?}", first.accepted_commits, carol.epoch(&group_id));

    // Then B1 arrives through the production ingest seam.
    let out_b1 = carol.ingest(b1.clone());
    println!("AFTER ingest B1 outcome={out_b1:?} state={:?}", state_of(&carol_storage, &b1));
    let second = carol.converge_stored_openmls_messages_at(&group_id, 2_000_000).unwrap();
    println!("AFTER second accepted={:?} deferred={:?} dropped={:?} epoch={:?}", second.accepted_commits, second.deferred_messages, second.dropped_messages, carol.epoch(&group_id));
    println!("AFTER b1 state={:?}", state_of(&carol_storage, &b1));

    // Parent B0 finally arrives.
    let out_b0 = carol.ingest(b0.clone());
    println!("AFTER ingest B0 outcome={out_b0:?}");
    let third = carol.converge_stored_openmls_messages_at(&group_id, 3_000_000).unwrap();
    println!("AFTER third accepted={:?} deferred={:?} dropped={:?} epoch={:?}", third.accepted_commits, third.deferred_messages, third.dropped_messages, carol.epoch(&group_id));
    println!("AFTER states a0={:?} b0={:?} b1={:?}", state_of(&carol_storage, &a0), state_of(&carol_storage, &b0), state_of(&carol_storage, &b1));
}

