(() => {
  'use strict';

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
    navVariant: 'A', // A | B | C | D
    todayHasLogs: true,
    syncing: false,
    lastSyncLabel: 'Last sync 2h ago',
    fakeBleEnabled: true,
    modelLoaded: true,
    previousDaySummary: {
      dateLabel: 'YESTERDAY • DEC 5',
      focus: 'PULL & HYPERTROPHY',
      setsCount: 16,
      volumeKg: 5420,
      kcal: 2180,
      proteinG: 142,
      carbsG: 235,
      fatG: 68,
    },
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
    workouts: [
      { id: 'w-1', exercise: 'Incline Dumbbell Press', setNumber: 1, weightKg: 10.0, reps: 12 },
      { id: 'w-2', exercise: 'Incline Dumbbell Press', setNumber: 2, weightKg: 12.5, reps: 10 },
      { id: 'w-3', exercise: 'Barbell Back Squat', setNumber: 1, weightKg: 80.0, reps: 6 },
    ],
    meals: [
      {
        id: 'm-1',
        slot: 'breakfast',
        name: 'My Protein Shake (Staple)',
        qty: '1 serving',
        kcal: 759,
        p: 55.3,
        c: 60.2,
        f: 34.4,
      },
      {
        id: 'm-2',
        slot: 'lunch',
        name: 'Toor Dal (cooked)',
        qty: '200 g',
        kcal: 232,
        p: 14.2,
        c: 38.0,
        f: 2.4,
      },
      {
        id: 'm-3',
        slot: 'lunch',
        name: 'Cooked White Rice',
        qty: '150 g',
        kcal: 195,
        p: 4.1,
        c: 42.3,
        f: 0.5,
      },
      {
        id: 'm-4',
        slot: 'lunch',
        name: 'Home Chapati (Staple)',
        qty: '2 pcs',
        kcal: 220,
        p: 6.4,
        c: 40.0,
        f: 4.0,
      },
    ],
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
    navPickBtns: Array.from(document.querySelectorAll('.nav-pick-btn')),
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

  function calcTotals() {
    return state.meals.reduce(
      (acc, m) => ({
        kcal: acc.kcal + Number(m.kcal),
        p: acc.p + Number(m.p),
        c: acc.c + Number(m.c),
        f: acc.f + Number(m.f),
      }),
      { kcal: 0, p: 0, c: 0, f: 0 }
    );
  }

  function parseSimulatedGemma(rawEntry) {
    const raw = rawEntry.raw_text.toLowerCase();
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
      state.workouts.push({
        id: `w-${Date.now()}`,
        exercise: 'Incline Dumbbell Press',
        setNumber: state.workouts.filter((w) => w.exercise === 'Incline Dumbbell Press').length + 1,
        weightKg: 10.0,
        reps: 12,
      });
      return;
    }

    if (raw.includes('barbel bench press')) {
      state.workouts.push({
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
      state.meals.push({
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
      state.meals.push(
        { id: `m-${Date.now()}-1`, slot: 'lunch', name: 'Toor Dal (cooked)', qty: '200 g', kcal: 232, p: 14.2, c: 38.0, f: 2.4 },
        { id: `m-${Date.now()}-2`, slot: 'lunch', name: 'Cooked White Rice', qty: '150 g', kcal: 195, p: 4.1, c: 42.3, f: 0.5 },
        { id: `m-${Date.now()}-3`, slot: 'lunch', name: 'Home Chapati (Staple)', qty: '2 pcs', kcal: ck, p: cp, c: cc, f: cf }
      );
      return;
    }

    if (raw.includes('whole egg omelet')) {
      state.meals.push(
        { id: `m-${Date.now()}-e1`, slot: 'dinner', name: 'Whole Egg Omelette', qty: '2 eggs', kcal: 144, p: 12.6, c: 0.8, f: 10.0 },
        { id: `m-${Date.now()}-e2`, slot: 'dinner', name: 'Boiled Egg Whites', qty: '3 whites', kcal: 51, p: 10.8, c: 0.6, f: 0.3 }
      );
      return;
    }

    state.meals.push({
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
    const btn = makeEl('button', 'sync-center-btn');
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
    el.navPickBtns.forEach((b) => b.classList.toggle('active', b.dataset.nav === state.navVariant));

    if (state.navVariant === 'A') {
      const wrap = makeEl('div', 'nav-opt-a');
      const cap = makeEl('div', 'capsule');
      cap.appendChild(makeTabBtn('home', 'Home', ICONS.home));
      cap.appendChild(makeTabBtn('workouts', 'Workouts', ICONS.workouts));
      cap.appendChild(makeSyncCenterBtn(false));
      cap.appendChild(makeTabBtn('meals', 'Meals', ICONS.meals));
      cap.appendChild(makeTabBtn('staples', 'Staples', ICONS.staples));
      wrap.appendChild(cap);
      el.footerHost.appendChild(wrap);
    } else if (state.navVariant === 'B') {
      const wrap = makeEl('div', 'nav-opt-b');
      const dock = makeEl('div', 'dock');
      dock.appendChild(makeTabBtn('home', 'Home', ICONS.home));
      dock.appendChild(makeTabBtn('workouts', 'Workouts', ICONS.workouts));
      dock.appendChild(makeEl('div', ''));
      dock.appendChild(makeTabBtn('meals', 'Meals', ICONS.meals));
      dock.appendChild(makeTabBtn('staples', 'Staples', ICONS.staples));
      const cradle = makeEl('div', 'medallion-cradle');
      cradle.appendChild(makeSyncCenterBtn(false));
      wrap.appendChild(dock);
      wrap.appendChild(cradle);
      el.footerHost.appendChild(wrap);
    } else if (state.navVariant === 'C') {
      const wrap = makeEl('div', 'nav-opt-c');
      const wingL = makeEl('div', 'wing');
      wingL.appendChild(makeTabBtn('home', 'Home', ICONS.home));
      wingL.appendChild(makeTabBtn('workouts', 'Workouts', ICONS.workouts));
      const wingR = makeEl('div', 'wing');
      wingR.appendChild(makeTabBtn('meals', 'Meals', ICONS.meals));
      wingR.appendChild(makeTabBtn('staples', 'Staples', ICONS.staples));
      wrap.appendChild(wingL);
      wrap.appendChild(wingR);
      wrap.insertBefore(makeSyncCenterBtn(false), wingR);
      el.footerHost.appendChild(wrap);
    } else {
      const wrap = makeEl('div', 'nav-opt-d');
      const dock = makeEl('div', 'dock');
      dock.appendChild(makeTabBtn('home', 'Home', ICONS.home));
      dock.appendChild(makeTabBtn('workouts', 'Workouts', ICONS.workouts));
      dock.appendChild(makeSyncCenterBtn(true));
      dock.appendChild(makeTabBtn('meals', 'Meals', ICONS.meals));
      dock.appendChild(makeTabBtn('staples', 'Staples', ICONS.staples));
      wrap.appendChild(dock);
      el.footerHost.appendChild(wrap);
    }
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
          state.meals.push({
            id: `m-${Date.now()}`,
            slot: slotSelect.value,
            name: nameInput.value.trim() || item.suggestedName,
            qty: '1 serving',
            ...vals,
          });
          state.needsReview = state.needsReview.filter((r) => r.id !== item.id);
          state.todayHasLogs = true;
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

  function renderPhone() {
    renderFooter();
    clearNode(el.phoneViewport);

    const hasToday = state.todayHasLogs && (state.workouts.length > 0 || state.meals.length > 0);
    const todayTotals = calcTotals();
    const todayVol = state.workouts.reduce((sum, w) => sum + w.weightKg * w.reps, 0);

    const displayStats = hasToday
      ? {
          isPrevFallback: false,
          eyebrow: 'SUNDAY, DEC 6',
          heroLabel: "TODAY'S PROGRESS",
          heroTitle: 'UPPER PUSH DAY',
          heroSub: `${state.workouts.length} sets • ${Math.round(todayTotals.kcal)} kcal • ${todayTotals.p.toFixed(0)}g P`,
          volumeKg: Math.round(todayVol),
          sets: state.workouts.length,
          kcal: Math.round(todayTotals.kcal),
          proteinG: todayTotals.p,
        }
      : {
          isPrevFallback: true,
          eyebrow: 'SUNDAY, DEC 6 • NO LOGS TODAY',
          heroLabel: "YESTERDAY'S PROGRESS (DEC 5)",
          heroTitle: state.previousDaySummary.focus,
          heroSub: `${state.previousDaySummary.setsCount} sets • ${state.previousDaySummary.kcal} kcal • ${state.previousDaySummary.proteinG}g P`,
          volumeKg: state.previousDaySummary.volumeKg,
          sets: state.previousDaySummary.setsCount,
          kcal: state.previousDaySummary.kcal,
          proteinG: state.previousDaySummary.proteinG,
        };

    if (state.activeTab === 'home') {
      const hdr = makeEl('div', 'phone-header');
      const leftH = makeEl('div');
      leftH.appendChild(makeEl('div', `eyebrow-date ${displayStats.isPrevFallback ? 'gold' : ''}`, displayStats.eyebrow));
      leftH.appendChild(makeEl('h2', '', 'ANJANEYA'));
      hdr.appendChild(leftH);

      const setupPill = makeEl('button', 'pill pill-silver', 'MODEL • BLE');
      setupPill.type = 'button';
      setupPill.onclick = () => {
        state.activeTab = 'settings';
        renderPhone();
      };
      hdr.appendChild(setupPill);
      el.phoneViewport.appendChild(hdr);

      // Hero Focus Card with monochrome gym image
      const hero = makeEl('div', 'hero-focus-card');
      const img = document.createElement('img');
      img.className = 'hero-bg-img';
      img.src = 'assets/img/photo-f104918371-500.jpg';
      img.alt = 'Strength athlete pressing dumbbell overhead';
      hero.appendChild(img);
      hero.appendChild(makeEl('div', 'hero-bg-scrim'));

      const hc = makeEl('div', 'hero-content');
      hc.appendChild(makeEl('span', 'pill pill-gold', displayStats.heroLabel));
      hc.appendChild(makeEl('h3', 'hero-title', displayStats.heroTitle));
      const sub = makeEl('div', 'panel-sub tabular', displayStats.heroSub);
      sub.style.margin = '0';
      hc.appendChild(sub);

      const heroCta = makeEl(
        'button',
        'btn-sturdy btn-chalk',
        displayStats.isPrevFallback ? `SYNC ${state.flashQueue.length} LOGS FOR TODAY` : 'VIEW WORKOUTS'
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

      // Weekly Consistency Dots
      const weekCard = makeEl('div', 'm-card');
      const wh = makeEl('div', 'm-row-between');
      wh.appendChild(makeEl('span', 'eyebrow-date', 'THIS WEEK'));
      wh.appendChild(makeEl('span', 'eyebrow-date gold', hasToday ? '6 / 7 ACTIVE' : '5 / 7 ACTIVE'));
      weekCard.appendChild(wh);
      const dots = makeEl('div', 'week-dots');
      const week = [
        ['M', true, false],
        ['T', true, false],
        ['W', true, false],
        ['T', true, false],
        ['F', true, false],
        ['S', true, false],
        ['S', hasToday, true],
      ];
      for (const [d, done, isToday] of week) {
        const col = makeEl('div', 'week-day');
        col.appendChild(makeEl('span', '', d));
        const dot = makeEl('div', `week-dot ${done ? 'done' : ''} ${isToday && !done ? 'today-ring' : ''}`, done ? '✓' : '');
        col.appendChild(dot);
        dots.appendChild(col);
      }
      weekCard.appendChild(dots);
      el.phoneViewport.appendChild(weekCard);

      // 2x2 Bento Grid
      const grid = makeEl('div', 'kpi-two-col');
      for (const [label, value, note, gold] of [
        ['VOLUME', `${displayStats.volumeKg.toLocaleString()} kg`, displayStats.isPrevFallback ? 'Yesterday' : 'Today', false],
        ['SETS LOGGED', `${displayStats.sets}`, `${state.flashQueue.length} queued on Pi`, false],
        ['CALORIES', `${displayStats.kcal.toLocaleString()}`, 'Deterministic sum', false],
        ['PROTEIN GOAL', `${displayStats.proteinG.toFixed(0)}g / 150g`, `${Math.round((displayStats.proteinG / 150) * 100)}% hit`, true],
      ]) {
        const kc = makeEl('div', 'm-card');
        kc.appendChild(makeEl('span', 'eyebrow-date', label));
        kc.appendChild(makeEl('div', `kpi-num ${gold ? 'kpi-gold' : ''}`, value));
        const nt = makeEl('div', 'panel-sub', note);
        nt.style.margin = '0';
        kc.appendChild(nt);
        grid.appendChild(kc);
      }
      el.phoneViewport.appendChild(grid);
    } else if (state.activeTab === 'workouts') {
      const hdr = makeEl('div', 'phone-header');
      hdr.appendChild(makeEl('h2', '', 'WORKOUTS'));
      hdr.appendChild(makeEl('span', 'pill pill-gold', state.todayHasLogs ? 'TODAY • DEC 6' : 'NO LOGS TODAY'));
      el.phoneViewport.appendChild(hdr);

      const banner = makeEl('div', 'workout-banner');
      const bImg = document.createElement('img');
      bImg.src = 'assets/img/photo-f19387212-960.jpg';
      bImg.alt = 'Olympic barbell resting on gym floor mat';
      banner.appendChild(bImg);
      banner.appendChild(makeEl('div', 'workout-banner-scrim'));
      const stats = makeEl('div', 'workout-banner-stats');
      const totalReps = state.workouts.reduce((s, w) => s + w.reps, 0);
      for (const [k, v, g] of [
        ['SETS', String(state.workouts.length), false],
        ['REPS', String(totalReps), false],
        ['VOLUME', `${Math.round(todayVol).toLocaleString()} kg`, true],
      ]) {
        const col = makeEl('div');
        col.appendChild(makeEl('div', 'eyebrow-date', k));
        col.appendChild(makeEl('div', `kpi-num ${g ? 'kpi-gold' : ''}`, v));
        stats.appendChild(col);
      }
      banner.appendChild(stats);
      el.phoneViewport.appendChild(banner);

      if (state.workouts.length === 0) {
        const empty = makeEl('div', 'm-card');
        empty.appendChild(makeEl('strong', '', 'No sets synced today yet'));
        empty.appendChild(makeEl('div', 'panel-sub', 'Press & hold on handheld, then tap SYNC in the bottom dock.'));
        el.phoneViewport.appendChild(empty);
      }

      const grouped = new Map();
      for (const w of state.workouts) {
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
      hdr.appendChild(makeEl('span', 'pill pill-silver', 'DETERMINISTIC'));
      el.phoneViewport.appendChild(hdr);

      const sumCard = makeEl('div', 'm-card');
      sumCard.appendChild(makeEl('span', 'eyebrow-date', 'DAILY TOTALS'));
      sumCard.appendChild(makeEl('div', 'kpi-num', `${Math.round(todayTotals.kcal).toLocaleString()} kcal`));
      const row = makeEl('div', 'm-row-between tabular');
      row.appendChild(makeEl('span', 'kpi-gold', `Protein: ${todayTotals.p.toFixed(1)}g`));
      row.appendChild(makeEl('span', '', `Carbs: ${todayTotals.c.toFixed(1)}g`));
      row.appendChild(makeEl('span', '', `Fat: ${todayTotals.f.toFixed(1)}g`));
      sumCard.appendChild(row);
      el.phoneViewport.appendChild(sumCard);

      const slotThumbs = {
        breakfast: ['assets/img/photo-f83080862-960.jpg', 'Oatmeal breakfast bowl'],
        lunch: ['assets/img/photo-f40816254-960.jpg', 'Indian dal in steel bowl'],
        dinner: ['assets/img/photo-f40816254-960.jpg', 'Dinner meal'],
        snacks: ['assets/img/photo-f83080862-960.jpg', 'Snack bowl'],
      };

      for (const slot of ['breakfast', 'lunch', 'dinner', 'snacks']) {
        const items = state.meals.filter((m) => m.slot === slot);
        if (items.length === 0) continue;
        const slotSum = items.reduce((a, b) => ({ kcal: a.kcal + b.kcal, p: a.p + b.p }), { kcal: 0, p: 0 });
        const card = makeEl('div', 'm-card');
        const ch = makeEl('div', 'm-row-between');
        const leftMeta = makeEl('div', '');
        leftMeta.style.display = 'flex';
        leftMeta.style.alignItems = 'center';
        leftMeta.style.gap = '10px';
        const thumb = document.createElement('img');
        thumb.className = 'meal-thumb';
        thumb.src = slotThumbs[slot][0];
        thumb.alt = slotThumbs[slot][1];
        leftMeta.appendChild(thumb);
        leftMeta.appendChild(makeEl('span', 'pill pill-gold', slot.toUpperCase()));
        ch.appendChild(leftMeta);
        ch.appendChild(makeEl('span', 'tabular', `${Math.round(slotSum.kcal)} kcal • ${slotSum.p.toFixed(1)}g P`));
        card.appendChild(ch);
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
          card.appendChild(rowBtn);
        }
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
      banner.style.minHeight = '76px';
      const kImg = document.createElement('img');
      kImg.src = 'assets/img/photo-f590288-500.jpg';
      kImg.alt = 'Cast iron kettlebell';
      banner.appendChild(kImg);
      banner.appendChild(makeEl('div', 'workout-banner-scrim'));
      const txtWrap = makeEl('div', 'workout-banner-stats');
      txtWrap.appendChild(makeEl('div', '', 'Injected into Gemma 4 E2B prompt on every offline BLE sync.'));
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
    if (state.todayHasLogs) {
      state.todayHasLogs = false;
      state.workouts = [];
      state.meals = [];
      el.dayStateBtn.textContent = 'Day State: Empty (Prev Day)';
    } else {
      state.todayHasLogs = true;
      state.workouts = [
        { id: 'w-1', exercise: 'Incline Dumbbell Press', setNumber: 1, weightKg: 10.0, reps: 12 },
        { id: 'w-2', exercise: 'Incline Dumbbell Press', setNumber: 2, weightKg: 12.5, reps: 10 },
        { id: 'w-3', exercise: 'Barbell Back Squat', setNumber: 1, weightKg: 80.0, reps: 6 },
      ];
      state.meals = [
        { id: 'm-1', slot: 'breakfast', name: 'My Protein Shake (Staple)', qty: '1 serving', kcal: 759, p: 55.3, c: 60.2, f: 34.4 },
        { id: 'm-2', slot: 'lunch', name: 'Toor Dal (cooked)', qty: '200 g', kcal: 232, p: 14.2, c: 38.0, f: 2.4 },
        { id: 'm-3', slot: 'lunch', name: 'Cooked White Rice', qty: '150 g', kcal: 195, p: 4.1, c: 42.3, f: 0.5 },
        { id: 'm-4', slot: 'lunch', name: 'Home Chapati (Staple)', qty: '2 pcs', kcal: 220, p: 6.4, c: 40.0, f: 4.0 },
      ];
      el.dayStateBtn.textContent = 'Day State: Today Has Logs';
    }
    renderPhone();
  });

  el.navPickBtns.forEach((btn) => {
    btn.addEventListener('click', () => {
      state.navVariant = btn.dataset.nav;
      renderFooter();
    });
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
