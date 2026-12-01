import test from 'node:test';
import assert from 'node:assert/strict';
import {
  resolveTrackByBuild,
  decodeAvailableUpdates,
  decodeSecureBootError,
  simulateEnrollmentGates,
  MODE_1_MASK,
  MODE_2_MASK,
  type GateScenario,
} from './secureBootLogic';

test('resolveTrackByBuild routes 26200+ to main, 10240-26199 to compat, <10240 to unsupported', () => {
  assert.equal(resolveTrackByBuild(26200).track, 'main');
  assert.equal(resolveTrackByBuild(26300).winCsFlagsSupported, true);
  assert.equal(resolveTrackByBuild(26199).track, 'compat');
  assert.equal(resolveTrackByBuild(19045).track, 'compat');
  assert.equal(resolveTrackByBuild(10240).track, 'compat');
  assert.equal(resolveTrackByBuild(10240).winCsFlagsSupported, false);
  assert.equal(resolveTrackByBuild(9600).track, 'unsupported');
  assert.equal(resolveTrackByBuild('not-a-build').track, 'invalid');
});

test('decodeAvailableUpdates accurately decodes Mode 1 (0x5944), Mode 2 (0x0040), decimal input, and DBX revocations', () => {
  const m1 = decodeAvailableUpdates('0x5944');
  assert.equal(m1.valid, true);
  assert.equal(m1.value, MODE_1_MASK);
  assert.equal(m1.activeBits.length, 6);
  assert.equal(m1.hasRevocationBits, false);
  assert.equal(m1.hasPendingAdditiveBits, true);

  const m1Dec = decodeAvailableUpdates('22852');
  assert.equal(m1Dec.hex, '0x5944');

  const m2 = decodeAvailableUpdates(MODE_2_MASK);
  assert.equal(m2.activeBits.length, 1);
  assert.equal(m2.activeBits[0].hex, '0x0040');
  assert.equal(m2.hasRevocationBits, false);

  const rev = decodeAvailableUpdates('0x59C4');
  assert.equal(rev.hasRevocationBits, true);
  assert.equal(rev.activeBits.some((b) => b.hex === '0x0080'), true);
});

test('decodeSecureBootError handles hex and signed 32-bit decimal DWORDs', () => {
  const ok = decodeSecureBootError('0x00000000');
  assert.equal(ok.severity, 'ok');

  const accessDeniedHex = decodeSecureBootError('0x80070005');
  assert.equal(accessDeniedHex.valid, true);
  assert.equal(accessDeniedHex.severity, 'error');
  assert.match(accessDeniedHex.title, /E_ACCESSDENIED/);

  // Signed 32-bit decimal representation of 0x80070005 is -2147024891
  const accessDeniedSigned = decodeSecureBootError(-2147024891);
  assert.equal(accessDeniedSigned.hex, '0x80070005');
  assert.match(accessDeniedSigned.title, /E_ACCESSDENIED/);
});

const BASE_SCENARIO: GateScenario = {
  selectedTrack: 'main',
  osBuild: 26200,
  firmwareType: 'uefi',
  secureBootEnabled: true,
  setupMode: 0,
  alreadyFullyCompliant: false,
  taskPresent: true,
  taskDisabled: false,
  payloadBinsPresent: true,
  pendingRebootOrBios: false,
  deploymentMode: '1',
  powerSource: 'ac',
  bitLockerState: 'active-rc2',
};

test('simulateEnrollmentGates keeps BitLocker untouched when aborting on battery at Check 5/7', () => {
  const res = simulateEnrollmentGates({ ...BASE_SCENARIO, powerSource: 'battery-abort' });
  assert.equal(res.exitCode, 6);
  assert.equal(res.bitLockerTouched, false);
  assert.equal(res.registryTouched, false);
  assert.equal(res.steps[4].status, 'block');
  assert.equal(res.steps[5].status, 'not-reached');
});

test('simulateEnrollmentGates handles wrong track (Exit 11), already compliant (Exit 0), and happy path', () => {
  const wrongTrack = simulateEnrollmentGates({ ...BASE_SCENARIO, osBuild: 19045 });
  assert.equal(wrongTrack.exitCode, 11);
  assert.equal(wrongTrack.bitLockerTouched, false);

  const compliant = simulateEnrollmentGates({ ...BASE_SCENARIO, alreadyFullyCompliant: true });
  assert.equal(compliant.exitCode, 0);
  assert.equal(compliant.outcome, 'skipped');
  assert.equal(compliant.bitLockerTouched, false);

  const happy = simulateEnrollmentGates(BASE_SCENARIO);
  assert.equal(happy.exitCode, 0);
  assert.equal(happy.outcome, 'staged');
  assert.equal(happy.bitLockerTouched, true);
  assert.equal(happy.registryTouched, true);
  assert.equal(happy.stagedMaskHex, '0x5944');
});
