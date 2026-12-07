(() => {
  'use strict';

  const TODAY_ISO = '2026-12-06';

  const HISTORY_DAYS = [
    { iso: '2026-11-23', dayNum: '23', dowShort: 'MON', header: 'MON, NOV 23', pill: 'NOV 23' },
    { iso: '2026-11-24', dayNum: '24', dowShort: 'TUE', header: 'TUE, NOV 24', pill: 'NOV 24' },
    { iso: '2026-11-25', dayNum: '25', dowShort: 'WED', header: 'WED, NOV 25', pill: 'NOV 25' },
    { iso: '2026-11-26', dayNum: '26', dowShort: 'THU', header: 'THU, NOV 26', pill: 'NOV 26' },
    { iso: '2026-11-27', dayNum: '27', dowShort: 'FRI', header: 'FRI, NOV 27', pill: 'NOV 27' },
    { iso: '2026-11-28', dayNum: '28', dowShort: 'SAT', header: 'SAT, NOV 28', pill: 'NOV 28' },
    { iso: '2026-11-29', dayNum: '29', dowShort: 'SUN', header: 'SUN, NOV 29 • 1W AGO', pill: 'NOV 29 • 1W AGO' },
    { iso: '2026-11-30', dayNum: '30', dowShort: 'MON', header: 'MON, NOV 30', pill: 'NOV 30' },
    { iso: '2026-12-01', dayNum: '1', dowShort: 'TUE', header: 'TUE, DEC 1', pill: 'DEC 1' },
    { iso: '2026-12-02', dayNum: '2', dowShort: 'WED', header: 'WED, DEC 2', pill: 'DEC 2' },
    { iso: '2026-12-03', dayNum: '3', dowShort: 'THU', header: 'THU, DEC 3', pill: 'DEC 3' },
    { iso: '2026-12-04', dayNum: '4', dowShort: 'FRI', header: 'FRI, DEC 4', pill: 'DEC 4' },
    { iso: '2026-12-05', dayNum: '5', dowShort: 'SAT', header: 'SAT, DEC 5 • YESTERDAY', pill: 'DEC 5 • YEST' },
    { iso: '2026-12-06', dayNum: '6', dowShort: 'SUN', header: 'SUNDAY, DEC 6', pill: 'TODAY • DEC 6' },
  ];

  const INITIAL_TODAY_WORKOUTS = () => [
    { id: 'w-1', exercise: 'Incline Dumbbell Press', setNumber: 1, weightKg: 10.0, reps: 12 },
    { id: 'w-2', exercise: 'Incline Dumbbell Press', setNumber: 2, weightKg: 12.5, reps: 10 },
    { id: 'w-3', exercise: 'Barbell Back Squat', setNumber: 1, weightKg: 80.0, reps: 6 },
  ];

  const INITIAL_TODAY_MEALS = () => [
    { id: 'm-1', slot: 'breakfast', name: 'My Protein Shake (Staple)', qty: '1 serving', kcal: 759, p: 55.3, c: 60.2, f: 34.4 },
    { id: 'm-2', slot: 'lunch', name: 'Toor Dal (cooked)', qty: '200 g', kcal: 232, p: 14.2, c: 38.0, f: 2.4 },
    { id: 'm-3', slot: 'lunch', name: 'Cooked White Rice', qty: '150 g', kcal: 195, p: 4.1, c: 42.3, f: 0.5 },
    { id: 'm-4', slot: 'lunch', name: 'Home Chapati (Staple)', qty: '2 pcs', kcal: 220, p: 6.4, c: 40.0, f: 4.0 },
  ];

  const state = {
    powerOn: true,
    oledState: 'READY',
    oledAsleep: false,
    sessionSec: 14,
    recMs: 0,
    timerTotal: 75,
    timerLeft: 75,
    timerElapsed: 0,
    alarmLeft: 10,
    speedMultiplier: 1,
    hapticMsg: 'IDLE',
    hapticBuzzing: false,
    lastSnippet: 'incline dumbell press...',
    lastSavedSeq: 1,
    nextSeq: 2,
    flashQueue: [
      {
        seq_id: 1,
        uuid: '8f1c-0001',
        raw_text: 'breakfast my protein shake',
      },
    ],
    activeTab: 'home', // home | workouts | meals | staples | settings
    navVariant: 'A', // A locked
    chartMetric: 'volume', // volume | kcal
    homeLogTab: 'workout', // workout | diet
    selectedDate: TODAY_ISO,
    todayHasLogs: true,
    syncing: false,
    lastSyncLabel: 'Last sync 2h ago',
    fakeBleEnabled: true,
    modelLoaded: true,
    staples: [
      {
        id: 'st-1',
        trigger: 'my protein shake',
        definition:
          '50g rolled oats + 400ml cow milk + 35g pea protein + 32g DiSano PB = 759 kcal · 55.3g P · 60.2g C · 34.4g F',
        kcal: 759,
        p: 55.3,
        c: 60.2,
        f: 34.4,
      },
      {
        id: 'st-2',
        trigger: 'home chapati',
        definition:
          '1 medium whole-wheat chapati (~35g atta, light ghee) = 110 kcal · 3.2g P · 20.0g C · 2.0g F',
        kcal: 110,
        p: 3.2,
        c: 20.0,
        f: 2.0,
      },
      {
        id: 'st-3',
        trigger: 'whole egg',
        definition: '1 large boiled/cooked whole egg = 72 kcal · 6.3g P · 0.4g C · 5.0g F',
        kcal: 72,
        p: 6.3,
        c: 0.4,
        f: 5.0,
      },
      {
        id: 'st-4',
        trigger: 'egg white',
        definition: '1 large boiled egg white = 17 kcal · 3.6g P · 0.2g C · 0.1g F',
        kcal: 17,
        p: 3.6,
        c: 0.2,
        f: 0.1,
      },
    ],
    logsByDate: {
      '2026-11-23': {
        focus: 'PUSH & SHOULDERS',
        workouts: [
          { id: 'w-23-1', exercise: 'Overhead Barbell Press', setNumber: 1, weightKg: 45.0, reps: 8 },
          { id: 'w-23-2', exercise: 'Overhead Barbell Press', setNumber: 2, weightKg: 45.0, reps: 8 },
          { id: 'w-23-3', exercise: 'Dumbbell Lateral Raise', setNumber: 1, weightKg: 10.0, reps: 15 },
        ],
        meals: [
          { id: 'm-23-1', slot: 'breakfast', name: 'My Protein Shake (Staple)', qty: '1 serving', kcal: 759, p: 55.3, c: 60.2, f: 34.4 },
          { id: 'm-23-2', slot: 'dinner', name: 'Paneer Bhurji + 2 Chapatis', qty: '1 plate', kcal: 540, p: 28.0, c: 44.0, f: 26.0 },
        ],
      },
      '2026-11-24': {
        focus: 'BACK & BICEPS',
        workouts: [
          { id: 'w-24-1', exercise: 'Lat Pulldown', setNumber: 1, weightKg: 55.0, reps: 10 },
          { id: 'w-24-2', exercise: 'Lat Pulldown', setNumber: 2, weightKg: 60.0, reps: 8 },
        ],
        meals: [
          { id: 'm-24-1', slot: 'breakfast', name: 'My Protein Shake (Staple)', qty: '1 serving', kcal: 759, p: 55.3, c: 60.2, f: 34.4 },
          { id: 'm-24-2', slot: 'lunch', name: 'Rajma + Boiled Rice', qty: '1 bowl', kcal: 480, p: 18.0, c: 82.0, f: 6.5 },
        ],
      },
      '2026-11-25': {
        focus: 'REST & RECOVERY',
        workouts: [],
        meals: [],
      },
      '2026-11-26': {
        focus: 'LOWER BODY STRENGTH',
        workouts: [
          { id: 'w-26-1', exercise: 'Barbell Back Squat', setNumber: 1, weightKg: 82.5, reps: 6 },
          { id: 'w-26-2', exercise: 'Romanian Deadlift', setNumber: 1, weightKg: 90.0, reps: 8 },
        ],
        meals: [
          { id: 'm-26-1', slot: 'breakfast', name: 'My Protein Shake (Staple)', qty: '1 serving', kcal: 759, p: 55.3, c: 60.2, f: 34.4 },
          { id: 'm-26-2', slot: 'dinner', name: '4 Whole Egg Bhurji + Chapati', qty: '1 plate', kcal: 510, p: 31.6, c: 42.0, f: 24.0 },
        ],
      },
      '2026-11-27': {
        focus: 'UPPER HYPERTROPHY',
        workouts: [
          { id: 'w-27-1', exercise: 'Incline Dumbbell Press', setNumber: 1, weightKg: 15.0, reps: 10 },
          { id: 'w-27-2', exercise: 'Chest-Supported Row', setNumber: 1, weightKg: 40.0, reps: 12 },
        ],
        meals: [
          { id: 'm-27-1', slot: 'breakfast', name: 'My Protein Shake (Staple)', qty: '1 serving', kcal: 759, p: 55.3, c: 60.2, f: 34.4 },
          { id: 'm-27-2', slot: 'lunch', name: 'Toor Dal + Rice + 2 Chapatis', qty: '1 meal', kcal: 647, p: 24.7, c: 120.3, f: 6.9 },
        ],
      },
      '2026-11-28': {
        focus: 'ARMS & CORE',
        workouts: [
          { id: 'w-28-1', exercise: 'EZ-Bar Curl', setNumber: 1, weightKg: 25.0, reps: 12 },
          { id: 'w-28-2', exercise: 'Rope Tricep Pushdown', setNumber: 1, weightKg: 22.5, reps: 12 },
        ],
        meals: [
          { id: 'm-28-1', slot: 'breakfast', name: 'My Protein Shake (Staple)', qty: '1 serving', kcal: 759, p: 55.3, c: 60.2, f: 34.4 },
          { id: 'm-28-2', slot: 'snacks', name: '5 Boiled Egg Whites + 1 Whole Egg', qty: '6 eggs', kcal: 157, p: 24.3, c: 1.4, f: 5.5 },
        ],
      },
      '2026-11-29': {
        focus: 'UPPER BODY & ARMS',
        workouts: [
          { id: 'w-29-1', exercise: 'Barbell Bench Press', setNumber: 1, weightKg: 75.0, reps: 8 },
          { id: 'w-29-2', exercise: 'Barbell Bench Press', setNumber: 2, weightKg: 75.0, reps: 7 },
          { id: 'w-29-3', exercise: 'Incline Dumbbell Press', setNumber: 1, weightKg: 15.0, reps: 12 },
          { id: 'w-29-4', exercise: 'Seated Cable Row', setNumber: 1, weightKg: 50.0, reps: 12 },
        ],
        meals: [
          { id: 'm-29-1', slot: 'breakfast', name: 'My Protein Shake (Staple)', qty: '1 serving', kcal: 759, p: 55.3, c: 60.2, f: 34.4 },
          { id: 'm-29-2', slot: 'lunch', name: 'Toor Dal + White Rice + 2 Chapatis', qty: '1 meal', kcal: 647, p: 24.7, c: 120.3, f: 6.9 },
          { id: 'm-29-3', slot: 'dinner', name: 'Paneer Bhurji + 2 Chapatis', qty: '150 g + 2 pcs', kcal: 639, p: 56.0, c: 44.5, f: 24.5 },
        ],
      },
      '2026-11-30': {
        focus: 'PUSH STRENGTH',
        workouts: [
          { id: 'w-30-1', exercise: 'Barbell Bench Press', setNumber: 1, weightKg: 77.5, reps: 6 },
          { id: 'w-30-2', exercise: 'Incline Dumbbell Press', setNumber: 1, weightKg: 15.0, reps: 10 },
        ],
        meals: [
          { id: 'm-30-1', slot: 'breakfast', name: 'My Protein Shake (Staple)', qty: '1 serving', kcal: 759, p: 55.3, c: 60.2, f: 34.4 },
          { id: 'm-30-2', slot: 'dinner', name: '2 Whole Eggs + 4 Egg Whites', qty: '6 eggs', kcal: 212, p: 27.0, c: 1.6, f: 10.4 },
        ],
      },
      '2026-12-01': {
        focus: 'PULL DAY',
        workouts: [
          { id: 'w-01-1', exercise: 'Barbell Bent-Over Row', setNumber: 1, weightKg: 60.0, reps: 10 },
          { id: 'w-01-2', exercise: 'Lat Pulldown', setNumber: 1, weightKg: 60.0, reps: 10 },
        ],
        meals: [
          { id: 'm-01-1', slot: 'breakfast', name: 'My Protein Shake (Staple)', qty: '1 serving', kcal: 759, p: 55.3, c: 60.2, f: 34.4 },
          { id: 'm-01-2', slot: 'lunch', name: 'Moong Dal Khichdi + Curd', qty: '300 g', kcal: 490, p: 21.0, c: 78.0, f: 9.0 },
        ],
      },
      '2026-12-02': {
        focus: 'LEG HYPERTROPHY',
        workouts: [
          { id: 'w-02-1', exercise: 'Barbell Back Squat', setNumber: 1, weightKg: 80.0, reps: 8 },
          { id: 'w-02-2', exercise: 'Walking Dumbbell Lunge', setNumber: 1, weightKg: 15.0, reps: 12 },
        ],
        meals: [
          { id: 'm-02-1', slot: 'breakfast', name: 'My Protein Shake (Staple)', qty: '1 serving', kcal: 759, p: 55.3, c: 60.2, f: 34.4 },
          { id: 'm-02-2', slot: 'dinner', name: 'Paneer Tikka Bowl', qty: '200 g', kcal: 560, p: 36.0, c: 18.0, f: 36.0 },
        ],
      },
      '2026-12-03': {
        focus: 'UPPER VOLUME',
        workouts: [
          { id: 'w-03-1', exercise: 'Dumbbell Shoulder Press', setNumber: 1, weightKg: 17.5, reps: 10 },
          { id: 'w-03-2', exercise: 'Cable Chest Fly', setNumber: 1, weightKg: 15.0, reps: 12 },
        ],
        meals: [
          { id: 'm-03-1', slot: 'breakfast', name: 'My Protein Shake (Staple)', qty: '1 serving', kcal: 759, p: 55.3, c: 60.2, f: 34.4 },
          { id: 'm-03-2', slot: 'lunch', name: 'Toor Dal + Rice + 2 Chapatis', qty: '1 meal', kcal: 647, p: 24.7, c: 120.3, f: 6.9 },
        ],
      },
      '2026-12-04': {
        focus: 'DEADLIFT & ARMS',
        workouts: [
          { id: 'w-04-1', exercise: 'Conventional Deadlift', setNumber: 1, weightKg: 110.0, reps: 5 },
          { id: 'w-04-2', exercise: 'Hammer Curl', setNumber: 1, weightKg: 15.0, reps: 10 },
        ],
        meals: [
          { id: 'm-04-1', slot: 'breakfast', name: 'My Protein Shake (Staple)', qty: '1 serving', kcal: 759, p: 55.3, c: 60.2, f: 34.4 },
          { id: 'm-04-2', slot: 'dinner', name: '3 Whole Egg Omelette + 2 Chapatis', qty: '1 plate', kcal: 436, p: 25.3, c: 41.2, f: 19.0 },
        ],
      },
      '2026-12-05': {
        focus: 'PULL & HYPERTROPHY',
        workouts: [
          { id: 'w-05-1', exercise: 'Weighted Pull-Ups', setNumber: 1, weightKg: 70.0, reps: 8 },
          { id: 'w-05-2', exercise: 'Weighted Pull-Ups', setNumber: 2, weightKg: 70.0, reps: 8 },
          { id: 'w-05-3', exercise: 'Chest-Supported Row', setNumber: 1, weightKg: 45.0, reps: 10 },
          { id: 'w-05-4', exercise: 'Face Pulls', setNumber: 1, weightKg: 20.0, reps: 15 },
        ],
        meals: [
          { id: 'm-05-1', slot: 'breakfast', name: 'My Protein Shake (Staple)', qty: '1 serving', kcal: 759, p: 55.3, c: 60.2, f: 34.4 },
          { id: 'm-05-2', slot: 'lunch', name: 'Rajma Chawal + 2 Chapatis', qty: '1 plate', kcal: 720, p: 28.0, c: 118.0, f: 14.0 },
          { id: 'm-05-3', slot: 'dinner', name: 'Paneer Bhurji + 3 Egg Whites', qty: '220 g', kcal: 701, p: 58.7, c: 56.8, f: 19.6 },
        ],
      },
      '2026-12-06': {
        focus: 'UPPER PUSH DAY',
        workouts: INITIAL_TODAY_WORKOUTS(),
        meals: INITIAL_TODAY_MEALS(),
      },
    },
    needsReview: [],
  };

  let idleSleepTimeout = null;
  let transcriptTimeout = null;
  let hapticTimeout = null;
  let recInterval = null;
  let mainTimerInterval = null;
  let splashTimeout = null;

  const el = {
    powerSwitchBtn: document.getElementById('powerSwitchBtn'),
    speedToggleBtn: document.getElementById('speedToggleBtn'),
    dayStateBtn: document.getElementById('dayStateBtn'),
    launchSplashBtn: document.getElementById('launchSplashBtn'),
    splashOverlay: document.getElementById('splashOverlay'),
    bleChip: document.getElementById('bleChip'),
    oledScreen: document.getElementById('oledScreen'),
    oledTopLeft: document.getElementById('oledTopLeft'),
    oledTopRight: document.getElementById('oledTopRight'),
    oledBody: document.getElementById('oledBody'),
    oledFooter: document.getElementById('oledFooter'),
    hapticStrip: document.getElementById('hapticStrip'),
    hapticState: document.getElementById('hapticState'),
    phraseSelect: document.getElementById('phraseSelect'),
    pttHoldBtn: document.getElementById('pttHoldBtn'),
    click1xBtn: document.getElementById('click1xBtn'),
    click2xBtn: document.getElementById('click2xBtn'),
    click3xBtn: document.getElementById('click3xBtn'),
    quickLogBtn: document.getElementById('quickLogBtn'),
    flashQueueList: document.getElementById('flashQueueList'),
    phoneViewport: document.getElementById('phoneViewport'),
    phoneLinkBadge: document.getElementById('phoneLinkBadge'),
    footerHost: document.getElementById('footerHost'),
    editSheet: document.getElementById('editSheet'),
    editSheetPanel: document.getElementById('editSheetPanel'),
  };

  const ICONS = {
    home: '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" aria-hidden="true"><path d="M3 10.5 12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6H9v6H4a1 1 0 0 1-1-1v-9.5Z" stroke="currentColor" stroke-width="2" stroke-linejoin="round"/></svg>',
    workouts: '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" aria-hidden="true"><path d="M6 7v10M18 7v10M3 10v4M21 10v4M6 12h12" stroke="currentColor" stroke-width="2" stroke-linecap="round"/></svg>',
    meals: '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" aria-hidden="true"><path d="M12 3v18M5 8c0 3 2 5 7 5M19 8c0 3-2 5-7 5" stroke="currentColor" stroke-width="2" stroke-linecap="round"/></svg>',
    staples: '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" aria-hidden="true"><path d="M4 7h16M4 12h16M4 17h10" stroke="currentColor" stroke-width="2" stroke-linecap="round"/></svg>',
    sync: '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" aria-hidden="true"><path d="M21 12a9 9 0 0 1-9 9m9-9a9 9 0 0 0-9-9m9 9H3m0 0 4-4m-4 4 4 4" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/></svg>',
  };

  function fmtMmSs(totalSec) {
    const m = String(Math.floor(totalSec / 60)).padStart(2, '0');
    const s = String(totalSec % 60).padStart(2, '0');
    return `${m}:${s}`;
  }

  function clearNode(node) {
    while (node.firstChild) node.removeChild(node.firstChild);
  }

  function makeEl(tag, className, text) {
    const n = document.createElement(tag);
    if (className) n.className = className;
    if (text !== undefined) n.textContent = text;
    return n;
  }

  function triggerSplash() {
    clearTimeout(splashTimeout);
    el.splashOverlay.classList.remove('hidden');
    splashTimeout = setTimeout(() => {
      el.splashOverlay.classList.add('hidden');
      state.activeTab = 'home';
      renderPhone();
    }, 1250);
  }

  function triggerHaptic(msg, durationMs = 450) {
    state.hapticMsg = msg;
    state.hapticBuzzing = true;
    renderHandheld();
    clearTimeout(hapticTimeout);
    hapticTimeout = setTimeout(() => {
      if (state.oledState !== 'TIMER_ALARM') {
        state.hapticBuzzing = false;
        state.hapticMsg = 'IDLE';
        renderHandheld();
      }
    }, durationMs);
  }

  function resetIdleSleep() {
    state.oledAsleep = false;
    clearTimeout(idleSleepTimeout);
    if (state.powerOn && state.oledState === 'READY') {
      idleSleepTimeout = setTimeout(() => {
        if (state.powerOn && state.oledState === 'READY') {
          state.oledAsleep = true;
          renderHandheld();
        }
      }, 15000);
    }
  }

  function stopRestTimer() {
    clearInterval(mainTimerInterval);
    mainTimerInterval = null;
  }

  function startRestTimer(totalSec, mode) {
    if (!state.powerOn) return;
    stopRestTimer();
    clearTimeout(transcriptTimeout);
    state.oledAsleep = false;
    state.oledState = mode;
    state.timerTotal = totalSec;
    state.timerLeft = totalSec;
    state.timerElapsed = 0;
    renderHandheld();

    const tickMs = Math.max(80, Math.round(1000 / state.speedMultiplier));
    mainTimerInterval = setInterval(() => {
      if (!state.powerOn) {
        stopRestTimer();
        return;
      }
      if (state.oledState === 'TIMER_SET_75' || state.oledState === 'TIMER_EX_100') {
        state.timerElapsed += 1;
        state.timerLeft = Math.max(0, state.timerTotal - state.timerElapsed);

        if (state.timerTotal === 75 && (state.timerElapsed === 60 || state.timerElapsed === 70)) {
          triggerHaptic(`PULSE 150ms (${state.timerLeft}s left)`, 600);
        } else if (state.timerTotal === 100 && (state.timerElapsed === 80 || state.timerElapsed === 90)) {
          triggerHaptic(`PULSE 150ms (${state.timerLeft}s left)`, 600);
        }

        if (state.timerLeft <= 0) {
          state.oledState = 'TIMER_ALARM';
          state.alarmLeft = 10;
          state.hapticBuzzing = true;
          state.hapticMsg = 'COMPLETION BUZZ (1x to stop)';
        }
        renderHandheld();
      } else if (state.oledState === 'TIMER_ALARM') {
        state.alarmLeft -= 1;
        if (state.alarmLeft <= 0) {
          silenceAlarmToReady();
        } else {
          renderHandheld();
        }
      }
    }, tickMs);
  }

  function silenceAlarmToReady() {
    stopRestTimer();
    state.hapticBuzzing = false;
    state.hapticMsg = 'IDLE';
    state.oledState = 'READY';
    resetIdleSleep();
    renderHandheld();
  }

  function beginRecording() {
    if (!state.powerOn || state.oledState === 'BOOT' || state.oledState === 'RECORDING') return;
    if (state.oledState === 'TIMER_ALARM') silenceAlarmToReady();
    stopRestTimer();
    clearTimeout(transcriptTimeout);
    state.oledAsleep = false;
    state.oledState = 'RECORDING';
    state.recMs = 0;
    el.pttHoldBtn.classList.add('recording');
    renderHandheld();

    recInterval = setInterval(() => {
      state.recMs += 200;
      if (state.recMs >= 30000) {
        finishRecording();
      } else {
        renderHandheld();
      }
    }, 200);
  }

  function finishRecording() {
    if (state.oledState !== 'RECORDING') return;
    clearInterval(recInterval);
    recInterval = null;
    el.pttHoldBtn.classList.remove('recording');

    const rawText = el.phraseSelect.value;
    const seq = state.nextSeq++;
    const uuid = `8f1c-${String(seq).padStart(4, '0')}`;
    state.flashQueue.push({ seq_id: seq, uuid, raw_text: rawText });
    state.lastSavedSeq = seq;
    state.lastSnippet = rawText.slice(0, 26) + (rawText.length > 26 ? '...' : '');
    state.oledState = 'TRANSCRIPT';
    renderHandheld();
    renderPhone();

    clearTimeout(transcriptTimeout);
    transcriptTimeout = setTimeout(() => {
      if (state.powerOn && state.oledState === 'TRANSCRIPT') {
        state.oledState = 'READY';
        resetIdleSleep();
        renderHandheld();
      }
    }, 8000);
  }

  function renderHandheld() {
    const on = state.powerOn;
    el.powerSwitchBtn.textContent = on ? 'Power Switch: ON' : 'Power Switch: OFF';
    el.powerSwitchBtn.className = on ? 'btn-sturdy btn-gold' : 'btn-sturdy';
    el.powerSwitchBtn.setAttribute('aria-pressed', String(on));
    el.bleChip.textContent = on ? 'BLE: ADV' : 'BLE: OFF';
    el.bleChip.className = on ? 'pill pill-gold' : 'pill pill-warn';
    el.phoneLinkBadge.textContent = on ? 'BLE • READY' : 'BLE • HANDHELD OFF';

    el.oledScreen.classList.toggle('oled-off', !on || state.oledAsleep);
    el.hapticStrip.classList.toggle('buzzing', state.hapticBuzzing);
    el.hapticStrip.classList.toggle('active-wave', on && state.oledState === 'RECORDING');
    el.hapticState.textContent = state.hapticMsg;

    clearNode(el.oledBody);
    el.oledFooter.className = 'oled-footer';

    if (!on) {
      el.oledTopLeft.textContent = 'POWER OFF';
      el.oledTopRight.textContent = '--:--';
      el.oledBody.appendChild(makeEl('div', 'oled-hero', 'OFF'));
      el.oledFooter.textContent = 'SPDT Switch Cut • Flash Safe';
    } else if (state.oledState === 'BOOT') {
      el.oledTopLeft.textContent = 'ANJANEYA';
      el.oledTopRight.textContent = 'v1.0';
      el.oledBody.appendChild(makeEl('div', 'oled-hero', 'ANJANEYA'));
      const track = makeEl('div', 'oled-bar-track');
      const fill = makeEl('div', 'oled-bar-fill');
      fill.style.width = '68%';
      track.appendChild(fill);
      el.oledBody.appendChild(track);
      el.oledFooter.textContent = 'Loading Moonshine Tiny STT...';
    } else if (state.oledState === 'READY') {
      el.oledTopLeft.textContent = `BLE:ADV Q:${state.flashQueue.length}`;
      el.oledTopRight.textContent = fmtMmSs(state.sessionSec);
      el.oledBody.appendChild(makeEl('div', 'oled-hero', 'READY'));
      el.oledBody.appendChild(makeEl('div', '', '2x: 75s SET  |  3x: 100s EX'));
      el.oledFooter.textContent = `Last: "${state.lastSnippet}"`;
    } else if (state.oledState === 'RECORDING') {
      el.oledTopLeft.textContent = `[REC] Q:${state.flashQueue.length}`;
      el.oledTopRight.textContent = fmtMmSs(state.sessionSec);
      const sec = Math.floor(state.recMs / 1000);
      el.oledBody.appendChild(makeEl('div', 'oled-hero', `● REC 00:${String(sec).padStart(2, '0')}`));
      el.oledBody.appendChild(makeEl('div', '', 'Capturing 16kHz PCM in RAM...'));
      el.oledFooter.textContent = 'Release button to transcribe';
    } else if (state.oledState === 'TRANSCRIPT') {
      const latest = state.flashQueue[state.flashQueue.length - 1];
      const text = latest ? latest.raw_text : state.lastSnippet;
      el.oledTopLeft.textContent = `SAVED #${state.lastSavedSeq}`;
      el.oledTopRight.textContent = `Q:${state.flashQueue.length}`;
      el.oledBody.appendChild(makeEl('div', 'oled-transcript', `"${text}"`));
      el.oledFooter.textContent = 'Hold: New Log • 1x: Ready';
    } else if (state.oledState === 'TIMER_SET_75' || state.oledState === 'TIMER_EX_100') {
      const isSet = state.oledState === 'TIMER_SET_75';
      el.oledTopLeft.textContent = isSet ? 'SET REST' : 'EX REST';
      el.oledTopRight.textContent = `Q:${state.flashQueue.length}`;
      el.oledBody.appendChild(makeEl('div', 'oled-hero', `${state.timerLeft}s`));
      const track = makeEl('div', 'oled-bar-track');
      const fill = makeEl('div', 'oled-bar-fill');
      const pct = Math.max(0, Math.min(100, (state.timerLeft / state.timerTotal) * 100));
      fill.style.width = `${pct}%`;
      track.appendChild(fill);
      el.oledBody.appendChild(track);
      el.oledFooter.textContent = isSet ? 'Haptic cues: 15s & 5s left' : 'Haptic cues: 20s & 10s left';
    } else if (state.oledState === 'TIMER_ALARM') {
      el.oledTopLeft.textContent = 'REST DONE';
      el.oledTopRight.textContent = `Q:${state.flashQueue.length}`;
      el.oledBody.appendChild(makeEl('div', 'oled-alarm-box', 'GO! LIFT'));
      el.oledFooter.className = 'oled-footer inverted';
      el.oledFooter.textContent = `1x CLICK TO SILENCE (${state.alarmLeft}s)`;
    }

    clearNode(el.flashQueueList);
    if (state.flashQueue.length === 0) {
      const empty = makeEl('div', 'flash-log-row');
      empty.appendChild(makeEl('span', '', 'Queue empty (all entries ACKed & cleared)'));
      empty.appendChild(makeEl('span', '', 'Q: 0'));
      el.flashQueueList.appendChild(empty);
    } else {
      for (const row of state.flashQueue.slice().reverse()) {
        const item = makeEl('div', 'flash-log-row');
        item.appendChild(makeEl('span', '', `#${row.seq_id}: "${row.raw_text}"`));
        item.appendChild(makeEl('span', '', 'UNSYNCED'));
        el.flashQueueList.appendChild(item);
      }
    }
  }

  function getDayMeta(iso) {
    return HISTORY_DAYS.find((d) => d.iso === iso) || HISTORY_DAYS[HISTORY_DAYS.length - 1];
  }

  function getDayRecord(iso = state.selectedDate) {
    if (!state.logsByDate[iso]) {
      state.logsByDate[iso] = { focus: 'REST DAY', workouts: [], meals: [] };
    }
    return state.logsByDate[iso];
  }

  function calcTotals(iso = state.selectedDate) {
    return getDayRecord(iso).meals.reduce(
      (acc, m) => ({
        kcal: acc.kcal + Number(m.kcal),
        p: acc.p + Number(m.p),
        c: acc.c + Number(m.c),
        f: acc.f + Number(m.f),
      }),
      { kcal: 0, p: 0, c: 0, f: 0 }
    );
  }

  function calcVolume(iso = state.selectedDate) {
    return getDayRecord(iso).workouts.reduce((sum, w) => sum + w.weightKg * w.reps, 0);
  }

  function stepDate(delta) {
    const idx = HISTORY_DAYS.findIndex((d) => d.iso === state.selectedDate);
    const next = idx + delta;
    if (next >= 0 && next < HISTORY_DAYS.length) {
      state.selectedDate = HISTORY_DAYS[next].iso;
      renderPhone();
    }
  }

  function openHistoryCalendarModal() {
    let pickerIso = state.selectedDate;
    openSheet((panel) => {
      const topRow = makeEl('div', 'm-row-between');
      const title = makeEl('h3', 'panel-title', 'History Calendar');
      title.id = 'sheetTitle';
      topRow.appendChild(title);
      topRow.appendChild(makeEl('span', 'pill pill-silver', 'DRIFT SQLITE'));
      panel.appendChild(topRow);

      const renderCalendarBody = () => {
        while (panel.children.length > 1) panel.removeChild(panel.lastChild);

        const chips = makeEl('div', 'history-chips');
        for (const [iso, lbl] of [
          ['2026-12-06', 'TODAY • DEC 6'],
          ['2026-12-05', 'YESTERDAY'],
          ['2026-11-29', '1W AGO • NOV 29'],
        ]) {
          const btn = makeEl('button', `pill ${pickerIso === iso ? 'pill-gold' : 'pill-silver'}`, lbl);
          btn.type = 'button';
          btn.onclick = () => {
            pickerIso = iso;
            renderCalendarBody();
          };
          chips.appendChild(btn);
        }
        panel.appendChild(chips);

        const calCard = makeEl('div', 'history-cal-card');
        calCard.appendChild(makeEl('span', 'eyebrow-date', 'NOV 23 – DEC 6, 2026 • GOLD DOT = LOGGED'));

        const grid = makeEl('div', 'history-cal-grid');
        for (const dow of ['M', 'T', 'W', 'T', 'F', 'S', 'S']) {
          grid.appendChild(makeEl('div', 'history-dow', dow));
        }
        for (const day of HISTORY_DAYS) {
          const rec = getDayRecord(day.iso);
          const hasLogs = rec.workouts.length > 0 || rec.meals.length > 0;
          const cell = makeEl('button', `cal-day-btn ${pickerIso === day.iso ? 'active' : ''} ${hasLogs ? '' : 'rest'}`);
          cell.type = 'button';
          cell.title = `${day.header} (${rec.workouts.length} sets, ${rec.meals.length} meals)`;
          cell.appendChild(makeEl('span', '', day.dayNum));
          if (hasLogs) cell.appendChild(makeEl('span', 'cal-dot'));
          cell.onclick = () => {
            pickerIso = day.iso;
            renderCalendarBody();
          };
          grid.appendChild(cell);
        }
        calCard.appendChild(grid);
        panel.appendChild(calCard);

        const preview = makeEl('div', 'cal-preview-box');
        const pMeta = getDayMeta(pickerIso);
        const pRec = getDayRecord(pickerIso);
        const pTot = calcTotals(pickerIso);
        const pVol = Math.round(calcVolume(pickerIso));
        preview.appendChild(makeEl('span', 'eyebrow-date gold', `${pMeta.header} • ${pRec.focus}`));
        preview.appendChild(
          makeEl(
            'div',
            'tabular',
            `${pRec.workouts.length} sets (${pVol.toLocaleString()} kg) • ${Math.round(pTot.kcal).toLocaleString()} kcal • ${pTot.p.toFixed(0)}g P`
          )
        );
        panel.appendChild(preview);

        const actions = makeEl('div', 'kpi-two-col');
        const cancel = makeEl('button', 'btn-sturdy', 'Close');
        cancel.type = 'button';
        cancel.onclick = closeSheet;
        const apply = makeEl('button', 'btn-sturdy btn-chalk', `Open ${pMeta.pill}`);
        apply.type = 'button';
        apply.onclick = () => {
          state.selectedDate = pickerIso;
          closeSheet();
          renderPhone();
        };
        actions.appendChild(cancel);
        actions.appendChild(apply);
        panel.appendChild(actions);
      };

      renderCalendarBody();
    });
  }

  function makeHistoryRail() {
    const rail = makeEl('div', 'date-rail');
    const quickDates = [
      ['2026-12-06', 'TODAY • DEC 6'],
      ['2026-12-05', 'YEST • DEC 5'],
      ['2026-12-04', 'DEC 4'],
      ['2026-12-03', 'DEC 3'],
      ['2026-11-29', '1W AGO • NOV 29'],
    ];
    for (const [iso, lbl] of quickDates) {
      const btn = makeEl('button', `pill ${state.selectedDate === iso ? 'pill-gold' : 'pill-silver'}`, lbl);
      btn.type = 'button';
      btn.onclick = () => {
        state.selectedDate = iso;
        renderPhone();
      };
      rail.appendChild(btn);
    }
    const more = makeEl('button', 'pill pill-silver', 'ALL DATES ▾');
    more.type = 'button';
    more.onclick = openHistoryCalendarModal;
    rail.appendChild(more);
    return rail;
  }

  function makeDateStepper() {
    const idx = HISTORY_DAYS.findIndex((d) => d.iso === state.selectedDate);
    const meta = getDayMeta(state.selectedDate);
    const wrap = makeEl('div', 'date-stepper');

    const prev = makeEl('button', 'date-step-btn', '‹');
    prev.type = 'button';
    prev.title = 'Previous Day';
    prev.disabled = idx <= 0;
    prev.onclick = () => stepDate(-1);

    const mid = makeEl('button', 'date-picker-btn', `${meta.pill} ▾`);
    mid.type = 'button';
    mid.title = 'Open persisted date history calendar';
    mid.onclick = openHistoryCalendarModal;

    const next = makeEl('button', 'date-step-btn', '›');
    next.type = 'button';
    next.title = 'Next Day';
    next.disabled = idx >= HISTORY_DAYS.length - 1;
    next.onclick = () => stepDate(1);

    wrap.appendChild(prev);
    wrap.appendChild(mid);
    wrap.appendChild(next);
    return wrap;
  }

  function parseSimulatedGemma(rawEntry) {
    const raw = rawEntry.raw_text.toLowerCase();
    const todayRec = getDayRecord(TODAY_ISO);
    if (raw.includes('panir burji')) {
      state.needsReview.push({
        id: `rev-${Date.now()}-${Math.random().toString(16).slice(2, 6)}`,
        rawText: rawEntry.raw_text,
        suggestedName: 'Paneer Bhurji',
        slot: 'snacks',
        kcal: 285,
        p: 18.0,
        c: 4.5,
        f: 21.5,
      });
      return;
    }

    if (raw.includes('incline dumbell press')) {
      todayRec.workouts.push({
        id: `w-${Date.now()}`,
        exercise: 'Incline Dumbbell Press',
        setNumber: todayRec.workouts.filter((w) => w.exercise === 'Incline Dumbbell Press').length + 1,
        weightKg: 10.0,
        reps: 12,
      });
      return;
    }

    if (raw.includes('barbel bench press')) {
      todayRec.workouts.push({
        id: `w-${Date.now()}`,
        exercise: 'Barbell Bench Press',
        setNumber: 2,
        weightKg: 60.0,
        reps: 8,
      });
      return;
    }

    const shakeStaple = state.staples.find((s) => raw.includes(s.trigger.toLowerCase()));
    if (raw.includes('my protein shake') && shakeStaple) {
      todayRec.meals.push({
        id: `m-${Date.now()}`,
        slot: 'breakfast',
        name: 'My Protein Shake (Staple)',
        qty: '1 serving',
        kcal: shakeStaple.kcal,
        p: shakeStaple.p,
        c: shakeStaple.c,
        f: shakeStaple.f,
      });
      return;
    }

    if (raw.includes('turdal')) {
      const chapati = state.staples.find((s) => s.trigger.toLowerCase() === 'home chapati');
      const ck = chapati ? chapati.kcal * 2 : 220;
      const cp = chapati ? chapati.p * 2 : 6.4;
      const cc = chapati ? chapati.c * 2 : 40.0;
      const cf = chapati ? chapati.f * 2 : 4.0;
      todayRec.meals.push(
        { id: `m-${Date.now()}-1`, slot: 'lunch', name: 'Toor Dal (cooked)', qty: '200 g', kcal: 232, p: 14.2, c: 38.0, f: 2.4 },
        { id: `m-${Date.now()}-2`, slot: 'lunch', name: 'Cooked White Rice', qty: '150 g', kcal: 195, p: 4.1, c: 42.3, f: 0.5 },
        { id: `m-${Date.now()}-3`, slot: 'lunch', name: 'Home Chapati (Staple)', qty: '2 pcs', kcal: ck, p: cp, c: cc, f: cf }
      );
      return;
    }

    if (raw.includes('whole egg omelet')) {
      todayRec.meals.push(
        { id: `m-${Date.now()}-e1`, slot: 'dinner', name: 'Whole Egg Omelette', qty: '2 eggs', kcal: 144, p: 12.6, c: 0.8, f: 10.0 },
        { id: `m-${Date.now()}-e2`, slot: 'dinner', name: 'Boiled Egg Whites', qty: '3 whites', kcal: 51, p: 10.8, c: 0.6, f: 0.3 }
      );
      return;
    }

    todayRec.meals.push({
      id: `m-${Date.now()}`,
      slot: 'snacks',
      name: rawEntry.raw_text,
      qty: '1 serving',
      kcal: 200,
      p: 10,
      c: 20,
      f: 8,
    });
  }

  function runSyncNow() {
    if (state.syncing || !state.powerOn) return;
    if (state.flashQueue.length === 0) {
      state.selectedDate = TODAY_ISO;
      state.lastSyncLabel = 'Synced just now (0 new)';
      renderPhone();
      return;
    }
    state.syncing = true;
    renderFooter();

    setTimeout(() => {
      const batch = state.flashQueue.splice(0, state.flashQueue.length);
      for (const entry of batch) {
        parseSimulatedGemma(entry);
      }
      state.todayHasLogs = true;
      state.selectedDate = TODAY_ISO;
      el.dayStateBtn.textContent = 'Day State: Today Has Logs';
      state.syncing = false;
      state.lastSyncLabel = `Synced ${batch.length} log(s) just now`;
      state.lastSnippet = 'Synced! Q: 0';
      renderHandheld();
      renderPhone();
    }, 650);
  }

  function makeTabBtn(tabId, label, iconSvg) {
    const btn = makeEl('button', `nav-item-btn ${state.activeTab === tabId ? 'active' : ''}`);
    btn.type = 'button';
    btn.innerHTML = iconSvg;
    btn.appendChild(makeEl('span', '', label));
    btn.onclick = () => {
      state.activeTab = tabId;
      renderPhone();
    };
    return btn;
  }

  function makeSyncCenterBtn(wide = false) {
    const btn = makeEl('button', `sync-center-btn ${state.flashQueue.length > 0 ? 'has-pending' : ''}`);
    btn.type = 'button';
    btn.disabled = state.syncing || !state.powerOn;
    btn.title = state.powerOn ? `Sync Now (${state.flashQueue.length} queued)` : 'Turn Handheld Power Switch ON to sync';
    btn.innerHTML = ICONS.sync;
    const lbl = state.syncing ? '...' : wide ? 'SYNC' : state.flashQueue.length > 0 ? `SYNC (${state.flashQueue.length})` : 'SYNC';
    btn.appendChild(makeEl('span', '', lbl));
    btn.onclick = runSyncNow;
    return btn;
  }

  function renderFooter() {
    clearNode(el.footerHost);
    const wrap = makeEl('div', 'nav-opt-a');
    const cap = makeEl('div', 'capsule');
    cap.appendChild(makeTabBtn('home', 'Home', ICONS.home));
    cap.appendChild(makeTabBtn('workouts', 'Workouts', ICONS.workouts));
    cap.appendChild(makeSyncCenterBtn(false));
    cap.appendChild(makeTabBtn('meals', 'Meals', ICONS.meals));
    cap.appendChild(makeTabBtn('staples', 'Staples', ICONS.staples));
    wrap.appendChild(cap);
    el.footerHost.appendChild(wrap);
  }

  function openSheet(renderFn) {
    clearNode(el.editSheetPanel);
    renderFn(el.editSheetPanel);
    el.editSheet.classList.remove('hidden');
  }

  function closeSheet() {
    el.editSheet.classList.add('hidden');
    clearNode(el.editSheetPanel);
  }

  function openWorkoutEdit(workout) {
    openSheet((panel) => {
      const title = makeEl('h3', 'panel-title', 'Edit Workout Set');
      title.id = 'sheetTitle';
      panel.appendChild(title);

      const exInput = makeEl('input', 'field-input');
      exInput.value = workout.exercise;
      const g1 = makeEl('div', 'field-group');
      g1.appendChild(makeEl('label', '', 'Exercise Name'));
      g1.appendChild(exInput);
      panel.appendChild(g1);

      const grid = makeEl('div', 'kpi-two-col');
      const wInput = makeEl('input', 'field-input');
      wInput.type = 'number';
      wInput.step = '0.5';
      wInput.value = String(workout.weightKg);
      const gw = makeEl('div', 'field-group');
      gw.appendChild(makeEl('label', '', 'Weight (kg)'));
      gw.appendChild(wInput);

      const rInput = makeEl('input', 'field-input');
      rInput.type = 'number';
      rInput.value = String(workout.reps);
      const gr = makeEl('div', 'field-group');
      gr.appendChild(makeEl('label', '', 'Reps'));
      gr.appendChild(rInput);
      grid.appendChild(gw);
      grid.appendChild(gr);
      panel.appendChild(grid);

      const actions = makeEl('div', 'kpi-two-col');
      const cancel = makeEl('button', 'btn-sturdy', 'Cancel');
      cancel.type = 'button';
      cancel.onclick = closeSheet;
      const save = makeEl('button', 'btn-sturdy btn-chalk', 'Save');
      save.type = 'button';
      save.onclick = () => {
        workout.exercise = exInput.value.trim() || workout.exercise;
        workout.weightKg = Number(wInput.value) || workout.weightKg;
        workout.reps = Number(rInput.value) || workout.reps;
        closeSheet();
        renderPhone();
      };
      actions.appendChild(cancel);
      actions.appendChild(save);
      panel.appendChild(actions);
    });
  }

  function openMealOrReviewEdit(item, isReview = false) {
    openSheet((panel) => {
      const title = makeEl('h3', 'panel-title', isReview ? 'Resolve Needs Review' : 'Edit Meal Entry');
      title.id = 'sheetTitle';
      panel.appendChild(title);

      if (isReview) {
        const raw = makeEl('div', 'flash-log-row');
        raw.textContent = `Raw: "${item.rawText}"`;
        panel.appendChild(raw);
      }

      const nameInput = makeEl('input', 'field-input');
      nameInput.value = isReview ? item.suggestedName : item.name;
      const g1 = makeEl('div', 'field-group');
      g1.appendChild(makeEl('label', '', 'Item Name'));
      g1.appendChild(nameInput);
      panel.appendChild(g1);

      const slotSelect = makeEl('select', 'field-input');
      for (const s of ['breakfast', 'lunch', 'dinner', 'snacks']) {
        const opt = document.createElement('option');
        opt.value = s;
        opt.textContent = s.toUpperCase();
        if (s === item.slot) opt.selected = true;
        slotSelect.appendChild(opt);
      }
      const gSlot = makeEl('div', 'field-group');
      gSlot.appendChild(makeEl('label', '', 'Meal Slot'));
      gSlot.appendChild(slotSelect);
      panel.appendChild(gSlot);

      const mGrid = makeEl('div', 'macro-inputs');
      const fields = [
        ['kcal', item.kcal],
        ['p', item.p],
        ['c', item.c],
        ['f', item.f],
      ].map(([k, val]) => {
        const wrap = makeEl('div', 'field-group');
        wrap.appendChild(makeEl('label', '', k.toUpperCase()));
        const inp = makeEl('input', 'field-input');
        inp.type = 'number';
        inp.step = '0.1';
        inp.value = String(val);
        wrap.appendChild(inp);
        mGrid.appendChild(wrap);
        return [k, inp];
      });
      panel.appendChild(mGrid);

      const actions = makeEl('div', 'kpi-two-col');
      const cancel = makeEl('button', 'btn-sturdy', 'Cancel');
      cancel.type = 'button';
      cancel.onclick = closeSheet;
      const save = makeEl('button', 'btn-sturdy btn-chalk', 'Save');
      save.type = 'button';
      save.onclick = () => {
        const vals = Object.fromEntries(fields.map(([k, inp]) => [k, Number(inp.value) || 0]));
        if (isReview) {
          getDayRecord(TODAY_ISO).meals.push({
            id: `m-${Date.now()}`,
            slot: slotSelect.value,
            name: nameInput.value.trim() || item.suggestedName,
            qty: '1 serving',
            ...vals,
          });
          state.needsReview = state.needsReview.filter((r) => r.id !== item.id);
          state.todayHasLogs = true;
          state.selectedDate = TODAY_ISO;
        } else {
          item.name = nameInput.value.trim() || item.name;
          item.slot = slotSelect.value;
          Object.assign(item, vals);
        }
        closeSheet();
        renderPhone();
      };
      actions.appendChild(cancel);
      actions.appendChild(save);
      panel.appendChild(actions);
    });
  }

  function openStapleModal(existing = null) {
    openSheet((panel) => {
      const title = makeEl('h3', 'panel-title', existing ? 'Edit Personal Staple' : 'Add Personal Staple');
      title.id = 'sheetTitle';
      panel.appendChild(title);

      const trigInput = makeEl('input', 'field-input');
      trigInput.placeholder = 'e.g. evening paneer wrap';
      trigInput.value = existing ? existing.trigger : '';
      const g1 = makeEl('div', 'field-group');
      g1.appendChild(makeEl('label', '', 'Spoken Trigger Phrase'));
      g1.appendChild(trigInput);
      panel.appendChild(g1);

      const defInput = makeEl('textarea', 'field-input');
      defInput.rows = 3;
      defInput.placeholder = 'Ingredients & macros injected into Gemma prompt';
      defInput.value = existing ? existing.definition : '';
      const g2 = makeEl('div', 'field-group');
      g2.appendChild(makeEl('label', '', 'Macro Definition'));
      g2.appendChild(defInput);
      panel.appendChild(g2);

      const actions = makeEl('div', 'kpi-two-col');
      const cancel = makeEl('button', 'btn-sturdy', 'Cancel');
      cancel.type = 'button';
      cancel.onclick = closeSheet;
      const save = makeEl('button', 'btn-sturdy btn-chalk', 'Save Staple');
      save.type = 'button';
      save.onclick = () => {
        const t = trigInput.value.trim();
        const d = defInput.value.trim();
        if (t && d) {
          if (existing) {
            existing.trigger = t;
            existing.definition = d;
          } else {
            state.staples.push({ id: `st-${Date.now()}`, trigger: t, definition: d, kcal: 250, p: 20, c: 20, f: 10 });
          }
        }
        closeSheet();
        renderPhone();
      };
      actions.appendChild(cancel);
      actions.appendChild(save);
      panel.appendChild(actions);
    });
  }

  function buildSvgRing({ outerPct, innerPct, centerVal, centerSub }) {
    const ns = 'http://www.w3.org/2000/svg';
    const svg = document.createElementNS(ns, 'svg');
    svg.setAttribute('viewBox', '0 0 120 120');
    svg.setAttribute('class', 'ring-gauge-svg');
    svg.setAttribute('aria-hidden', 'true');

    const defs = document.createElementNS(ns, 'defs');
    const grad = document.createElementNS(ns, 'linearGradient');
    grad.setAttribute('id', 'goldArcGrad');
    grad.setAttribute('x1', '0%');
    grad.setAttribute('y1', '0%');
    grad.setAttribute('x2', '100%');
    grad.setAttribute('y2', '100%');
    const s1 = document.createElementNS(ns, 'stop');
    s1.setAttribute('offset', '0%');
    s1.setAttribute('stop-color', '#F0D6AB');
    const s2 = document.createElementNS(ns, 'stop');
    s2.setAttribute('offset', '100%');
    s2.setAttribute('stop-color', '#9F7B4B');
    grad.appendChild(s1);
    grad.appendChild(s2);
    defs.appendChild(grad);
    svg.appendChild(defs);

    const makeCircle = (r, stroke, w, dashArray, dashOffset) => {
      const c = document.createElementNS(ns, 'circle');
      c.setAttribute('cx', '60');
      c.setAttribute('cy', '60');
      c.setAttribute('r', String(r));
      c.setAttribute('fill', 'none');
      c.setAttribute('stroke', stroke);
      c.setAttribute('stroke-width', String(w));
      c.setAttribute('stroke-linecap', 'round');
      if (dashArray) c.setAttribute('stroke-dasharray', dashArray);
      if (dashOffset !== undefined) c.setAttribute('stroke-dashoffset', String(dashOffset));
      return c;
    };

    const rOuter = 52;
    const cOuter = 2 * Math.PI * rOuter;
    svg.appendChild(makeCircle(rOuter, 'rgba(255,255,255,0.08)', 7.5));
    svg.appendChild(
      makeCircle(rOuter, 'url(#goldArcGrad)', 7.5, String(cOuter), cOuter * (1 - Math.max(0.04, Math.min(1, outerPct / 100))))
    );

    const rInner = 40;
    const cInner = 2 * Math.PI * rInner;
    svg.appendChild(makeCircle(rInner, 'rgba(255,255,255,0.06)', 5));
    svg.appendChild(
      makeCircle(rInner, 'rgba(228,228,231,0.78)', 5, String(cInner), cInner * (1 - Math.max(0.04, Math.min(1, innerPct / 100))))
    );

    const box = makeEl('div', 'ring-gauge-box');
    box.appendChild(svg);
    const ctr = makeEl('div', 'ring-center-readout');
    ctr.appendChild(makeEl('div', 'ring-pct tabular', centerVal));
    ctr.appendChild(makeEl('div', 'ring-sub', centerSub));
    box.appendChild(ctr);
    return box;
  }

  function buildLineChart(weekDates, values, activeIdx, unitLabel) {
    const wrap = makeEl('div', 'line-chart-wrap');
    const activeVal = values[activeIdx] || 0;
    const activeLeftPct = ((14 + (activeIdx / Math.max(1, values.length - 1)) * 292) / 320) * 100;
    const callout = makeEl('span', 'line-chart-callout tabular', `${activeVal.toLocaleString()} ${unitLabel}`);
    callout.style.left = `${Math.max(12, Math.min(88, activeLeftPct))}%`;
    wrap.appendChild(callout);

    const ns = 'http://www.w3.org/2000/svg';
    const svg = document.createElementNS(ns, 'svg');
    svg.setAttribute('viewBox', '0 0 320 92');
    svg.setAttribute('class', 'line-chart-svg');
    svg.setAttribute('aria-hidden', 'true');

    const defs = document.createElementNS(ns, 'defs');
    const areaGrad = document.createElementNS(ns, 'linearGradient');
    areaGrad.setAttribute('id', 'sparkFillGrad');
    areaGrad.setAttribute('x1', '0');
    areaGrad.setAttribute('y1', '0');
    areaGrad.setAttribute('x2', '0');
    areaGrad.setAttribute('y2', '1');
    const a1 = document.createElementNS(ns, 'stop');
    a1.setAttribute('offset', '0%');
    a1.setAttribute('stop-color', 'rgba(212, 175, 122, 0.34)');
    const a2 = document.createElementNS(ns, 'stop');
    a2.setAttribute('offset', '100%');
    a2.setAttribute('stop-color', 'rgba(212, 175, 122, 0)');
    areaGrad.appendChild(a1);
    areaGrad.appendChild(a2);
    defs.appendChild(areaGrad);
    svg.appendChild(defs);

    for (const gy of [20, 48, 76]) {
      const grid = document.createElementNS(ns, 'line');
      grid.setAttribute('x1', '10');
      grid.setAttribute('x2', '310');
      grid.setAttribute('y1', String(gy));
      grid.setAttribute('y2', String(gy));
      grid.setAttribute('stroke', 'rgba(255,255,255,0.06)');
      grid.setAttribute('stroke-width', '1');
      svg.appendChild(grid);
    }

    const maxVal = Math.max(1, ...values);
    const pts = values.map((v, i) => ({
      x: 14 + (i / Math.max(1, values.length - 1)) * 292,
      y: 78 - (v / maxVal) * 60,
    }));

    let lineD = `M ${pts[0].x.toFixed(1)} ${pts[0].y.toFixed(1)}`;
    for (let i = 1; i < pts.length; i++) {
      const prev = pts[i - 1];
      const curr = pts[i];
      const cx = ((prev.x + curr.x) / 2).toFixed(1);
      lineD += ` C ${cx} ${prev.y.toFixed(1)}, ${cx} ${curr.y.toFixed(1)}, ${curr.x.toFixed(1)} ${curr.y.toFixed(1)}`;
    }
    const areaD = `${lineD} L ${pts[pts.length - 1].x.toFixed(1)} 84 L ${pts[0].x.toFixed(1)} 84 Z`;

    const area = document.createElementNS(ns, 'path');
    area.setAttribute('d', areaD);
    area.setAttribute('fill', 'url(#sparkFillGrad)');
    svg.appendChild(area);

    const path = document.createElementNS(ns, 'path');
    path.setAttribute('d', lineD);
    path.setAttribute('fill', 'none');
    path.setAttribute('stroke', '#E6C999');
    path.setAttribute('stroke-width', '2.5');
    path.setAttribute('stroke-linecap', 'round');
    svg.appendChild(path);

    pts.forEach((pt, idx) => {
      const isAct = idx === activeIdx;
      if (isAct) {
        const halo = document.createElementNS(ns, 'circle');
        halo.setAttribute('cx', pt.x.toFixed(1));
        halo.setAttribute('cy', pt.y.toFixed(1));
        halo.setAttribute('r', '8');
        halo.setAttribute('fill', 'rgba(212, 175, 122, 0.28)');
        svg.appendChild(halo);
      }
      const dot = document.createElementNS(ns, 'circle');
      dot.setAttribute('cx', pt.x.toFixed(1));
      dot.setAttribute('cy', pt.y.toFixed(1));
      dot.setAttribute('r', isAct ? '4.2' : '3');
      dot.setAttribute('fill', isAct ? '#F5F4F0' : 'rgba(212, 175, 122, 0.8)');
      svg.appendChild(dot);
    });
    wrap.appendChild(svg);

    const dayRow = makeEl('div', 'line-chart-days');
    weekDates.forEach((wd, i) => {
      const btn = makeEl('button', `line-day-btn ${wd.iso === state.selectedDate ? 'active' : ''}`, wd.dowShort);
      btn.type = 'button';
      btn.title = `${wd.header}: ${values[i].toLocaleString()} ${unitLabel}`;
      btn.onclick = () => {
        state.selectedDate = wd.iso;
        renderPhone();
      };
      dayRow.appendChild(btn);
    });
    wrap.appendChild(dayRow);
    return wrap;
  }

  function buildDateRibbon() {
    const ribbon = makeEl('div', 'date-ribbon');
    const selectedIdx = HISTORY_DAYS.findIndex((d) => d.iso === state.selectedDate);
    const start = Math.max(0, Math.min(HISTORY_DAYS.length - 7, selectedIdx - 3));
    const slice = HISTORY_DAYS.slice(start, start + 7);
    for (const d of slice) {
      const rec = getDayRecord(d.iso);
      const hasLogs = rec.workouts.length > 0 || rec.meals.length > 0;
      const pill = makeEl('button', `ribbon-pill ${d.iso === state.selectedDate ? 'active' : ''}`);
      pill.type = 'button';
      pill.title = d.header;
      pill.appendChild(makeEl('span', '', d.dowShort.slice(0, 1)));
      pill.appendChild(makeEl('strong', 'tabular', d.dayNum));
      if (hasLogs) pill.appendChild(makeEl('span', 'ribbon-dot'));
      pill.onclick = () => {
        state.selectedDate = d.iso;
        renderPhone();
      };
      ribbon.appendChild(pill);
    }
    return ribbon;
  }

  function renderPhone() {
    renderFooter();
    clearNode(el.phoneViewport);

    const isToday = state.selectedDate === TODAY_ISO;
    const selectedMeta = getDayMeta(state.selectedDate);
    const activeRec = getDayRecord(state.selectedDate);
    const activeTotals = calcTotals(state.selectedDate);
    const activeVol = calcVolume(state.selectedDate);

    const todayRec = getDayRecord(TODAY_ISO);
    const hasToday = state.todayHasLogs && (todayRec.workouts.length > 0 || todayRec.meals.length > 0);
    const prevRec = getDayRecord('2026-12-05');
    const prevTotals = calcTotals('2026-12-05');
    const prevVol = calcVolume('2026-12-05');

    let displayStats;
    if (!isToday) {
      displayStats = {
        isPrevFallback: false,
        isHistorical: true,
        eyebrow: `${selectedMeta.header} • STORED`,
        heroLabel: selectedMeta.iso === '2026-11-29' ? '1 WEEK AGO • NOV 29' : selectedMeta.pill,
        heroTitle: activeRec.focus,
        heroSub: `${activeRec.workouts.length} sets • ${Math.round(activeTotals.kcal)} kcal • ${activeTotals.p.toFixed(0)}g P`,
        volumeKg: Math.round(activeVol),
        sets: activeRec.workouts.length,
        kcal: Math.round(activeTotals.kcal),
        proteinG: activeTotals.p,
        dayNote: 'Persisted locally',
      };
    } else if (hasToday) {
      displayStats = {
        isPrevFallback: false,
        isHistorical: false,
        eyebrow: 'SUNDAY, DEC 6',
        heroLabel: "TODAY'S PROGRESS",
        heroTitle: activeRec.focus,
        heroSub: `${activeRec.workouts.length} sets • ${Math.round(activeTotals.kcal)} kcal • ${activeTotals.p.toFixed(0)}g P`,
        volumeKg: Math.round(activeVol),
        sets: activeRec.workouts.length,
        kcal: Math.round(activeTotals.kcal),
        proteinG: activeTotals.p,
        dayNote: 'Today',
      };
    } else {
      displayStats = {
        isPrevFallback: true,
        isHistorical: false,
        eyebrow: 'SUNDAY, DEC 6 • NO LOGS TODAY',
        heroLabel: "YESTERDAY'S PROGRESS (DEC 5)",
        heroTitle: prevRec.focus,
        heroSub: `${prevRec.workouts.length} sets • ${Math.round(prevTotals.kcal)} kcal • ${prevTotals.p.toFixed(0)}g P`,
        volumeKg: Math.round(prevVol),
        sets: prevRec.workouts.length,
        kcal: Math.round(prevTotals.kcal),
        proteinG: prevTotals.p,
        dayNote: 'Yesterday',
      };
    }

    if (state.activeTab === 'home') {
      const hdr = makeEl('div', 'phone-header');
      const leftH = makeEl('div');
      const eb = makeEl('button', `eyebrow-date ${displayStats.isPrevFallback || displayStats.isHistorical ? 'gold' : ''}`, `${displayStats.eyebrow} ▾`);
      eb.type = 'button';
      eb.style.background = 'transparent';
      eb.style.border = 'none';
      eb.style.padding = '0';
      eb.style.cursor = 'pointer';
      eb.title = 'Tap to jump to any stored date';
      eb.onclick = openHistoryCalendarModal;
      leftH.appendChild(eb);
      leftH.appendChild(makeEl('h2', '', 'ANJANEYA'));
      hdr.appendChild(leftH);

      const rightControls = makeEl('div');
      rightControls.style.display = 'flex';
      rightControls.style.alignItems = 'center';
      rightControls.style.gap = '6px';
      if (!isToday) {
        const backToday = makeEl('button', 'pill pill-gold', 'TODAY');
        backToday.type = 'button';
        backToday.onclick = () => {
          state.selectedDate = TODAY_ISO;
          renderPhone();
        };
        rightControls.appendChild(backToday);
      }
      const setupPill = makeEl('button', 'pill pill-silver', 'Setup • Ready');
      setupPill.type = 'button';
      setupPill.onclick = () => {
        state.activeTab = 'settings';
        renderPhone();
      };
      rightControls.appendChild(setupPill);
      hdr.appendChild(rightControls);
      el.phoneViewport.appendChild(hdr);

      // Full-Bleed Photographic Hero Card with Frosted Glass Pills
      const hero = makeEl('div', 'hero-focus-card');
      const img = document.createElement('img');
      img.className = 'hero-bg-img';
      img.src = 'assets/img/home-hero.jpg';
      img.alt = 'Athlete performing single-arm dumbbell row on dark gym floor';
      hero.appendChild(img);
      hero.appendChild(makeEl('div', 'hero-bg-scrim'));

      const hc = makeEl('div', 'hero-content');
      const badges = makeEl('div', 'hero-glass-meta');
      badges.appendChild(makeEl('span', 'pill pill-gold', displayStats.heroLabel));
      badges.appendChild(makeEl('span', 'pill pill-silver', `${state.flashQueue.length} QUEUED`));
      hc.appendChild(badges);
      hc.appendChild(makeEl('h3', 'hero-title', displayStats.heroTitle));
      const sub = makeEl('div', 'panel-sub tabular', displayStats.heroSub);
      sub.style.margin = '0';
      sub.style.color = 'var(--text-primary)';
      hc.appendChild(sub);

      const heroCta = makeEl(
        'button',
        'btn-sturdy btn-chalk',
        displayStats.isPrevFallback ? `SYNC ${state.flashQueue.length} LOGS FOR TODAY` : 'OPEN WORKOUTS'
      );
      heroCta.type = 'button';
      heroCta.style.minHeight = '42px';
      heroCta.style.fontSize = '14px';
      heroCta.onclick = () => {
        if (displayStats.isPrevFallback) {
          runSyncNow();
        } else {
          state.activeTab = 'workouts';
          renderPhone();
        }
      };
      hc.appendChild(heroCta);
      hero.appendChild(hc);
      el.phoneViewport.appendChild(hero);

      if (state.needsReview.length > 0) {
        const warn = makeEl('button', 'm-card m-card-warn');
        warn.type = 'button';
        const r = makeEl('div', 'm-row-between');
        r.style.width = '100%';
        r.appendChild(makeEl('span', '', `${state.needsReview.length} entry needs review — tap to fix`));
        r.appendChild(makeEl('span', 'pill pill-warn', 'FIX'));
        warn.appendChild(r);
        warn.onclick = () => openMealOrReviewEdit(state.needsReview[0], true);
        el.phoneViewport.appendChild(warn);
      }

      // Creative Dual-Ring Macro & Readiness Card
      const proteinPct = Math.round((displayStats.proteinG / 150) * 100);
      const kcalPct = Math.round((displayStats.kcal / 2200) * 100);
      const ringCard = makeEl('div', 'm-card');
      const rHdr = makeEl('div', 'm-row-between');
      rHdr.appendChild(makeEl('span', 'eyebrow-date', `DAILY READINESS • ${displayStats.dayNote.toUpperCase()}`));
      rHdr.appendChild(makeEl('span', 'pill pill-gold', `${displayStats.proteinG.toFixed(0)}g / 150g P`));
      ringCard.appendChild(rHdr);

      const ringLayout = makeEl('div', 'ring-card-layout');
      ringLayout.appendChild(
        buildSvgRing({
          outerPct: proteinPct,
          innerPct: kcalPct,
          centerVal: `${Math.min(100, proteinPct)}%`,
          centerSub: 'PROTEIN',
        })
      );
      const metricsCol = makeEl('div', 'ring-metrics-col');
      for (const [lbl, val, gold] of [
        ['VOLUME', `${displayStats.volumeKg.toLocaleString()} kg`, false],
        ['CALORIES', `${displayStats.kcal.toLocaleString()} kcal`, false],
        ['SETS LOGGED', `${displayStats.sets} sets`, true],
      ]) {
        const ms = makeEl('div', 'glass-mini-stat');
        ms.appendChild(makeEl('span', 'eyebrow-date', lbl));
        ms.appendChild(makeEl('strong', gold ? 'kpi-gold' : '', val));
        metricsCol.appendChild(ms);
      }
      ringLayout.appendChild(metricsCol);
      ringCard.appendChild(ringLayout);
      el.phoneViewport.appendChild(ringCard);

      // Swipeable Recent Logs Deck (Workout <-> Diet directly on Home)
      const swipeSource = isToday && !hasToday ? prevRec : activeRec;
      const deckCard = makeEl('div', 'm-card');
      const dh = makeEl('div', 'm-row-between');
      dh.appendChild(makeEl('span', 'eyebrow-date', 'RECENT LOGS • SWIPE'));
      const logSeg = makeEl('div', 'segmented-toggle');
      for (const [tabId, label] of [['workout', 'Workout'], ['diet', 'Diet']]) {
        const b = makeEl('button', `seg-btn ${state.homeLogTab === tabId ? 'active' : ''}`, label);
        b.type = 'button';
        b.onclick = () => {
          state.homeLogTab = tabId;
          renderPhone();
        };
        logSeg.appendChild(b);
      }
      dh.appendChild(logSeg);
      deckCard.appendChild(dh);

      let startX = null;
      deckCard.addEventListener('pointerdown', (e) => { startX = e.clientX; });
      deckCard.addEventListener('pointerup', (e) => {
        if (startX === null) return;
        const dx = e.clientX - startX;
        startX = null;
        if (Math.abs(dx) > 36) {
          state.homeLogTab = dx < 0 ? 'diet' : 'workout';
          renderPhone();
        }
      });

      if (state.homeLogTab === 'workout') {
        const recentW = swipeSource.workouts.slice(-2);
        if (recentW.length === 0) {
          deckCard.appendChild(makeEl('div', 'panel-sub', 'No workout sets logged yet.'));
        } else {
          for (const w of recentW) {
            const row = makeEl('button', 'sub-row');
            row.type = 'button';
            row.appendChild(makeEl('span', '', `${w.exercise} • Set ${w.setNumber}`));
            row.appendChild(makeEl('strong', 'tabular kpi-gold', `${w.weightKg} kg × ${w.reps} reps`));
            row.onclick = () => openWorkoutEdit(w);
            deckCard.appendChild(row);
          }
        }
      } else {
        const recentM = swipeSource.meals.slice(-2);
        if (recentM.length === 0) {
          deckCard.appendChild(makeEl('div', 'panel-sub', 'No meals logged yet.'));
        } else {
          for (const m of recentM) {
            const row = makeEl('button', 'sub-row');
            row.type = 'button';
            row.appendChild(makeEl('span', '', `${m.name} • ${m.slot}`));
            row.appendChild(makeEl('strong', 'tabular kpi-gold', `${Math.round(m.kcal)} kcal • ${m.p.toFixed(0)}g P`));
            row.onclick = () => openMealOrReviewEdit(m, false);
            deckCard.appendChild(row);
          }
        }
      }
      el.phoneViewport.appendChild(deckCard);

      // Interactive 7-Day Capsule Bar Chart + Floating Peak Callout + Smooth Bezier Sparkline
      const weekDates = HISTORY_DAYS.slice(7); // Nov 30 - Dec 6
      const weekValues = weekDates.map((wd) =>
        state.chartMetric === 'volume' ? Math.round(calcVolume(wd.iso)) : Math.round(calcTotals(wd.iso).kcal)
      );
      const maxWeekVal = Math.max(1, ...weekValues);
      let activeWeekIdx = weekDates.findIndex((wd) => wd.iso === state.selectedDate);
      if (activeWeekIdx === -1) activeWeekIdx = weekDates.length - 1;

      const trendCard = makeEl('div', 'm-card');
      const th = makeEl('div', 'm-row-between');
      const tTitle = makeEl('div');
      tTitle.appendChild(makeEl('span', 'eyebrow-date', '7-DAY FLUID MOMENTUM'));
      const calLink = makeEl('button', 'eyebrow-date gold', 'ALL HISTORY ▾');
      calLink.type = 'button';
      calLink.style.background = 'transparent';
      calLink.style.border = 'none';
      calLink.style.padding = '0';
      calLink.style.display = 'block';
      calLink.style.cursor = 'pointer';
      calLink.onclick = openHistoryCalendarModal;
      tTitle.appendChild(calLink);
      th.appendChild(tTitle);

      const seg = makeEl('div', 'segmented-toggle');
      for (const [metricId, label] of [
        ['volume', 'VOL'],
        ['kcal', 'KCAL'],
      ]) {
        const sb = makeEl('button', `seg-btn ${state.chartMetric === metricId ? 'active' : ''}`, label);
        sb.type = 'button';
        sb.onclick = () => {
          state.chartMetric = metricId;
          renderPhone();
        };
        seg.appendChild(sb);
      }
      th.appendChild(seg);
      trendCard.appendChild(th);
      trendCard.appendChild(
        buildLineChart(
          weekDates,
          weekValues,
          activeWeekIdx,
          state.chartMetric === 'volume' ? 'kg' : 'kcal'
        )
      );
      el.phoneViewport.appendChild(trendCard);
    } else if (state.activeTab === 'workouts') {
      const hdr = makeEl('div', 'phone-header');
      hdr.appendChild(makeEl('h2', '', 'WORKOUTS'));
      hdr.appendChild(makeDateStepper());
      el.phoneViewport.appendChild(hdr);
      el.phoneViewport.appendChild(buildDateRibbon());

      const banner = makeEl('div', 'workout-banner');
      const bImg = document.createElement('img');
      bImg.src = 'assets/img/photo-f19387212-960.jpg';
      bImg.alt = 'Olympic barbell resting on gym floor mat';
      banner.appendChild(bImg);
      banner.appendChild(makeEl('div', 'workout-banner-scrim'));
      const bHead = makeEl('div', 'm-row-between');
      bHead.style.position = 'relative';
      bHead.style.zIndex = '1';
      bHead.appendChild(makeEl('span', 'pill pill-gold', activeRec.focus));
      bHead.appendChild(makeEl('span', 'pill pill-silver', selectedMeta.pill));
      banner.appendChild(bHead);

      const stats = makeEl('div', 'workout-banner-stats');
      const totalReps = activeRec.workouts.reduce((s, w) => s + w.reps, 0);
      for (const [k, v, g] of [
        ['SETS', String(activeRec.workouts.length), false],
        ['REPS', String(totalReps), false],
        ['VOLUME', `${Math.round(activeVol).toLocaleString()} kg`, true],
      ]) {
        const col = makeEl('div', 'glass-stat-chip');
        col.appendChild(makeEl('div', 'eyebrow-date', k));
        col.appendChild(makeEl('div', `kpi-num ${g ? 'kpi-gold' : ''}`, v));
        stats.appendChild(col);
      }
      banner.appendChild(stats);
      el.phoneViewport.appendChild(banner);

      if (activeRec.workouts.length === 0) {
        const empty = makeEl('div', 'm-card');
        empty.appendChild(makeEl('strong', '', isToday ? 'No sets synced today yet' : `No sets logged on ${selectedMeta.pill}`));
        empty.appendChild(
          makeEl(
            'div',
            'panel-sub',
            isToday
              ? 'Press & hold on handheld, then tap SYNC — or tap any date in the ribbon above.'
              : 'Use ‹ or › above, or tap the date pill to open the History Calendar.'
          )
        );
        el.phoneViewport.appendChild(empty);
      }

      const grouped = new Map();
      for (const w of activeRec.workouts) {
        if (!grouped.has(w.exercise)) grouped.set(w.exercise, []);
        grouped.get(w.exercise).push(w);
      }
      for (const [exercise, sets] of grouped.entries()) {
        const card = makeEl('div', 'm-card');
        const ch = makeEl('div', 'm-row-between');
        ch.appendChild(makeEl('strong', '', exercise));
        ch.appendChild(makeEl('span', 'pill pill-gold', `${sets.length} SETS`));
        card.appendChild(ch);
        for (const s of sets) {
          const row = makeEl('button', 'sub-row');
          row.type = 'button';
          row.appendChild(makeEl('span', '', `SET ${s.setNumber}`));
          row.appendChild(makeEl('strong', 'tabular', `${s.weightKg} kg`));
          row.appendChild(makeEl('strong', 'tabular kpi-gold', `${s.reps} reps`));
          row.appendChild(makeEl('span', 'pill pill-silver', 'EDIT'));
          row.onclick = () => openWorkoutEdit(s);
          card.appendChild(row);
        }
        el.phoneViewport.appendChild(card);
      }
    } else if (state.activeTab === 'meals') {
      const hdr = makeEl('div', 'phone-header');
      hdr.appendChild(makeEl('h2', '', 'MEALS & MACROS'));
      hdr.appendChild(makeDateStepper());
      el.phoneViewport.appendChild(hdr);
      el.phoneViewport.appendChild(buildDateRibbon());

      const pPct = Math.min(100, Math.round((activeTotals.p / 150) * 100));
      const cPct = Math.min(100, Math.round((activeTotals.c / 260) * 100));
      const fPct = Math.min(100, Math.round((activeTotals.f / 75) * 100));
      const kPct = Math.min(100, Math.round((activeTotals.kcal / 2200) * 100));

      const sumCard = makeEl('div', 'm-card');
      const sh = makeEl('div', 'm-row-between');
      sh.appendChild(makeEl('span', 'eyebrow-date', `DAILY TOTALS • ${isToday ? 'TODAY' : selectedMeta.pill}`));
      sh.appendChild(makeEl('span', 'pill pill-gold', `${Math.round(activeTotals.kcal).toLocaleString()} KCAL`));
      sumCard.appendChild(sh);

      const macroRingWrap = makeEl('div', 'ring-card-layout');
      macroRingWrap.appendChild(
        buildSvgRing({
          outerPct: pPct,
          innerPct: kPct,
          centerVal: `${pPct}%`,
          centerSub: 'PROTEIN',
        })
      );
      const barsCol = makeEl('div', 'ring-metrics-col');
      for (const [mName, mVal, mGoal, mPct] of [
        ['PROTEIN', `${activeTotals.p.toFixed(1)}g`, '150g', pPct],
        ['CARBS', `${activeTotals.c.toFixed(1)}g`, '260g', cPct],
        ['FAT', `${activeTotals.f.toFixed(1)}g`, '75g', fPct],
      ]) {
        const pw = makeEl('div', 'macro-prog-wrap');
        const pr = makeEl('div', 'm-row-between');
        pr.appendChild(makeEl('span', 'eyebrow-date', mName));
        pr.appendChild(makeEl('span', 'eyebrow-date gold tabular', `${mVal} / ${mGoal}`));
        pw.appendChild(pr);
        const tr = makeEl('div', 'macro-prog-track');
        const fl = makeEl('div', 'macro-prog-fill');
        fl.style.width = `${mPct}%`;
        tr.appendChild(fl);
        pw.appendChild(tr);
        barsCol.appendChild(pw);
      }
      macroRingWrap.appendChild(barsCol);
      sumCard.appendChild(macroRingWrap);
      el.phoneViewport.appendChild(sumCard);

      if (activeRec.meals.length === 0) {
        const empty = makeEl('div', 'm-card');
        empty.appendChild(makeEl('strong', '', isToday ? 'No meals synced today yet' : `No meals logged on ${selectedMeta.pill}`));
        empty.appendChild(
          makeEl('div', 'panel-sub', 'Use ‹ or tap any day in the ribbon above to browse stored days (e.g. Nov 29).')
        );
        el.phoneViewport.appendChild(empty);
      }

      const slotThumbs = {
        breakfast: ['assets/img/meal-breakfast.jpg', 'Oatmeal, berries, yogurt and nuts breakfast bowls'],
        lunch: ['assets/img/meal-lunch.jpg', 'Grilled chicken, tomatoes, cucumber and quinoa lunch bowl'],
        snacks: ['assets/img/meal-snacks.jpg', 'Fresh fruits, mixed nuts and healthy snacks spread'],
        dinner: ['assets/img/meal-dinner.jpg', 'Paneer and chickpea curry with chapati and raita'],
      };

      for (const slot of ['breakfast', 'lunch', 'dinner', 'snacks']) {
        const items = activeRec.meals.filter((m) => m.slot === slot);
        if (items.length === 0) continue;
        const slotSum = items.reduce((a, b) => ({ kcal: a.kcal + b.kcal, p: a.p + b.p }), { kcal: 0, p: 0 });
        const card = makeEl('div', 'm-card meal-slot-card');

        const heroSlot = makeEl('div', 'meal-slot-hero');
        const thumb = document.createElement('img');
        thumb.src = slotThumbs[slot][0];
        thumb.alt = slotThumbs[slot][1];
        heroSlot.appendChild(thumb);
        heroSlot.appendChild(makeEl('div', 'meal-slot-scrim'));
        heroSlot.appendChild(makeEl('span', 'pill pill-gold', slot.toUpperCase()));
        heroSlot.appendChild(makeEl('span', 'pill pill-silver tabular', `${Math.round(slotSum.kcal)} kcal • ${slotSum.p.toFixed(1)}g P`));
        card.appendChild(heroSlot);

        const body = makeEl('div', 'meal-slot-body');
        for (const item of items) {
          const rowBtn = makeEl('button', 'sub-row');
          rowBtn.type = 'button';
          const left = makeEl('div');
          left.style.textAlign = 'left';
          left.appendChild(makeEl('div', '', item.name));
          left.appendChild(makeEl('div', 'panel-sub', item.qty));
          left.lastChild.style.margin = '0';
          const right = makeEl('div', 'tabular');
          right.style.textAlign = 'right';
          right.appendChild(makeEl('strong', '', `${Math.round(item.kcal)} kcal`));
          right.appendChild(makeEl('div', 'panel-sub', `${item.p}P ${item.c}C ${item.f}F`));
          right.lastChild.style.margin = '0';
          rowBtn.appendChild(left);
          rowBtn.appendChild(right);
          rowBtn.onclick = () => openMealOrReviewEdit(item, false);
          body.appendChild(rowBtn);
        }
        card.appendChild(body);
        el.phoneViewport.appendChild(card);
      }
    } else if (state.activeTab === 'staples') {
      const hdr = makeEl('div', 'phone-header');
      hdr.appendChild(makeEl('h2', '', 'PERSONAL STAPLES'));
      const addBtn = makeEl('button', 'btn-sturdy btn-chalk', '+ ADD');
      addBtn.type = 'button';
      addBtn.style.minHeight = '40px';
      addBtn.onclick = () => openStapleModal(null);
      hdr.appendChild(addBtn);
      el.phoneViewport.appendChild(hdr);

      const banner = makeEl('div', 'workout-banner');
      banner.style.minHeight = '86px';
      const kImg = document.createElement('img');
      kImg.src = 'assets/img/photo-f590288-500.jpg';
      kImg.alt = 'Cast iron kettlebell';
      banner.appendChild(kImg);
      banner.appendChild(makeEl('div', 'workout-banner-scrim'));
      const txtWrap = makeEl('div', 'workout-banner-stats');
      const noteChip = makeEl('div', 'glass-stat-chip');
      noteChip.appendChild(makeEl('div', 'eyebrow-date gold', 'LOCAL GEMMA 4 E2B PROMPT CONTEXT'));
      noteChip.appendChild(makeEl('div', '', 'Staples inject exact Indian & kitchen macros on every offline BLE sync.'));
      txtWrap.appendChild(noteChip);
      banner.appendChild(txtWrap);
      el.phoneViewport.appendChild(banner);

      for (const st of state.staples) {
        const card = makeEl('button', 'm-card');
        card.type = 'button';
        card.style.textAlign = 'left';
        card.style.cursor = 'pointer';
        const ch = makeEl('div', 'm-row-between');
        ch.style.width = '100%';
        ch.appendChild(makeEl('span', 'pill pill-gold', `"${st.trigger}"`));
        ch.appendChild(makeEl('span', 'pill pill-silver', 'EDIT'));
        card.appendChild(ch);
        card.appendChild(makeEl('div', '', st.definition));
        const macroRow = makeEl('div', 'hero-glass-meta');
        macroRow.appendChild(makeEl('span', 'pill pill-silver tabular', `${st.kcal} kcal`));
        macroRow.appendChild(makeEl('span', 'pill pill-gold tabular', `${st.p}g P`));
        macroRow.appendChild(makeEl('span', 'pill pill-silver tabular', `${st.c}g C`));
        macroRow.appendChild(makeEl('span', 'pill pill-silver tabular', `${st.f}g F`));
        card.appendChild(macroRow);
        card.onclick = () => openStapleModal(st);
        el.phoneViewport.appendChild(card);
      }
    } else if (state.activeTab === 'settings') {
      const hdr = makeEl('div', 'phone-header');
      const backBtn = makeEl('button', 'pill pill-silver', '← HOME');
      backBtn.type = 'button';
      backBtn.onclick = () => {
        state.activeTab = 'home';
        renderPhone();
      };
      hdr.appendChild(backBtn);
      hdr.appendChild(makeEl('h2', '', 'MODEL & BLE'));
      el.phoneViewport.appendChild(hdr);

      const llm = makeEl('div', 'm-card');
      const lh = makeEl('div', 'm-row-between');
      lh.appendChild(makeEl('strong', '', 'Gemma 4 E2B (.litertlm)'));
      lh.appendChild(makeEl('span', 'pill pill-gold', state.modelLoaded ? 'LOADED' : 'MISSING'));
      llm.appendChild(lh);
      llm.appendChild(makeEl('div', 'panel-sub', 'Offline LiteRT-LM runtime • Moto G54 5G (12 GB RAM)'));
      llm.lastChild.style.margin = '0';
      el.phoneViewport.appendChild(llm);

      const ble = makeEl('div', 'm-card');
      const bh = makeEl('div', 'm-row-between');
      bh.appendChild(makeEl('strong', '', 'BLE Transport'));
      const toggleBtn = makeEl('button', 'btn-sturdy btn-gold-outline', state.fakeBleEnabled ? 'SIMULATOR' : 'REAL BLE');
      toggleBtn.type = 'button';
      toggleBtn.onclick = () => {
        state.fakeBleEnabled = !state.fakeBleEnabled;
        renderPhone();
      };
      bh.appendChild(toggleBtn);
      ble.appendChild(bh);
      el.phoneViewport.appendChild(ble);
    }
  }

  // Event bindings
  el.launchSplashBtn.addEventListener('click', triggerSplash);
  el.splashOverlay.addEventListener('click', () => {
    clearTimeout(splashTimeout);
    el.splashOverlay.classList.add('hidden');
  });

  el.dayStateBtn.addEventListener('click', () => {
    state.selectedDate = TODAY_ISO;
    const todayRec = getDayRecord(TODAY_ISO);
    if (state.todayHasLogs) {
      state.todayHasLogs = false;
      todayRec.workouts = [];
      todayRec.meals = [];
      el.dayStateBtn.textContent = 'Day State: Empty (Prev Day)';
    } else {
      state.todayHasLogs = true;
      todayRec.workouts = INITIAL_TODAY_WORKOUTS();
      todayRec.meals = INITIAL_TODAY_MEALS();
      el.dayStateBtn.textContent = 'Day State: Today Has Logs';
    }
    renderPhone();
  });

  el.powerSwitchBtn.addEventListener('click', () => {
    state.powerOn = !state.powerOn;
    stopRestTimer();
    clearInterval(recInterval);
    clearTimeout(transcriptTimeout);
    state.hapticBuzzing = false;
    state.hapticMsg = 'IDLE';
    if (state.powerOn) {
      state.oledAsleep = false;
      state.oledState = 'BOOT';
      state.sessionSec = 0;
      renderHandheld();
      setTimeout(() => {
        if (state.powerOn && state.oledState === 'BOOT') {
          state.oledState = 'READY';
          resetIdleSleep();
          renderHandheld();
        }
      }, 900);
    } else {
      state.oledState = 'OFF';
      renderHandheld();
    }
    renderPhone();
  });

  el.speedToggleBtn.addEventListener('click', () => {
    state.speedMultiplier = state.speedMultiplier === 1 ? 10 : 1;
    el.speedToggleBtn.textContent = `Timer Speed: ${state.speedMultiplier}x`;
    el.speedToggleBtn.setAttribute('aria-pressed', String(state.speedMultiplier === 10));
    if (state.oledState === 'TIMER_SET_75' || state.oledState === 'TIMER_EX_100') {
      const mode = state.oledState;
      const left = state.timerLeft;
      const total = state.timerTotal;
      const elapsed = state.timerElapsed;
      startRestTimer(total, mode);
      state.timerLeft = left;
      state.timerElapsed = elapsed;
      renderHandheld();
    }
  });

  el.click1xBtn.addEventListener('click', () => {
    if (!state.powerOn) return;
    if (state.oledState === 'TIMER_ALARM') {
      silenceAlarmToReady();
    } else {
      state.oledAsleep = false;
      if (state.oledState === 'TRANSCRIPT') state.oledState = 'READY';
      resetIdleSleep();
      renderHandheld();
    }
  });

  el.click2xBtn.addEventListener('click', () => startRestTimer(75, 'TIMER_SET_75'));
  el.click3xBtn.addEventListener('click', () => startRestTimer(100, 'TIMER_EX_100'));

  el.pttHoldBtn.addEventListener('mousedown', beginRecording);
  el.pttHoldBtn.addEventListener('mouseup', finishRecording);
  el.pttHoldBtn.addEventListener('mouseleave', () => {
    if (state.oledState === 'RECORDING') finishRecording();
  });
  el.pttHoldBtn.addEventListener('touchstart', (e) => {
    e.preventDefault();
    beginRecording();
  });
  el.pttHoldBtn.addEventListener('touchend', (e) => {
    e.preventDefault();
    finishRecording();
  });

  el.quickLogBtn.addEventListener('click', () => {
    if (!state.powerOn) return;
    beginRecording();
    setTimeout(finishRecording, 600);
  });

  setInterval(() => {
    if (state.powerOn) {
      state.sessionSec += 1;
      if (state.oledState === 'READY' || state.oledState === 'RECORDING') {
        el.oledTopRight.textContent = fmtMmSs(state.sessionSec);
      }
    }
  }, 1000);

  resetIdleSleep();
  renderHandheld();
  renderPhone();
})();
