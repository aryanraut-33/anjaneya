(() => {
  'use strict';

  const state = {
    powerOn: true,
    oledState: 'READY', // OFF | BOOT | READY | RECORDING | TRANSCRIPT | TIMER_SET_75 | TIMER_EX_100 | TIMER_ALARM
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
    activeTab: 'sync', // sync | workouts | meals | staples | settings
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
    recentFeed: [
      {
        kind: 'WORKOUT',
        title: 'Incline Dumbbell Press',
        sub: 'Set 1 • 10.0 kg × 12 reps',
      },
      {
        kind: 'DIET',
        title: 'Breakfast • My Protein Shake',
        sub: '759 kcal • 55.3g P • 60.2g C • 34.4g F',
      },
    ],
  };

  let idleSleepTimeout = null;
  let transcriptTimeout = null;
  let hapticTimeout = null;
  let recInterval = null;
  let mainTimerInterval = null;

  const el = {
    powerSwitchBtn: document.getElementById('powerSwitchBtn'),
    speedToggleBtn: document.getElementById('speedToggleBtn'),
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
    navBtns: Array.from(document.querySelectorAll('.nav-btn')),
    editSheet: document.getElementById('editSheet'),
    editSheetPanel: document.getElementById('editSheetPanel'),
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
    el.powerSwitchBtn.className = on ? 'btn-sturdy btn-primary' : 'btn-sturdy';
    el.powerSwitchBtn.setAttribute('aria-pressed', String(on));
    el.bleChip.textContent = on ? 'BLE: ADV' : 'BLE: OFF';
    el.bleChip.className = on ? 'pill pill-emerald' : 'pill pill-amber';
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

    // Flash queue rows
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
      state.recentFeed.unshift({
        kind: 'REVIEW',
        title: `Raw: "${rawEntry.raw_text.slice(0, 26)}..."`,
        sub: 'Gemma retry needed — tap to review',
      });
      return;
    }

    if (raw.includes('incline dumbell press')) {
      state.workouts.push({
        id: `w-${Date.now()}`,
        exercise: 'Incline Dumbbell Press',
        setNumber: 1,
        weightKg: 10.0,
        reps: 12,
      });
      state.recentFeed.unshift({
        kind: 'WORKOUT',
        title: 'Incline Dumbbell Press',
        sub: 'Set 1 • 10.0 kg × 12 reps',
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
      state.recentFeed.unshift({
        kind: 'WORKOUT',
        title: 'Barbell Bench Press',
        sub: 'Set 2 • 60.0 kg × 8 reps',
      });
      return;
    }

    // Check Personal Staples first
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
      state.recentFeed.unshift({
        kind: 'DIET',
        title: 'Breakfast • My Protein Shake',
        sub: `${shakeStaple.kcal} kcal • ${shakeStaple.p}g P`,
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
      state.recentFeed.unshift({
        kind: 'DIET',
        title: 'Lunch • Toor Dal, Rice, 2 Chapati',
        sub: `${Math.round(232 + 195 + ck)} kcal • ${(14.2 + 4.1 + cp).toFixed(1)}g P`,
      });
      return;
    }

    if (raw.includes('whole egg omelet')) {
      state.meals.push(
        { id: `m-${Date.now()}-e1`, slot: 'dinner', name: 'Whole Egg Omelette', qty: '2 eggs', kcal: 144, p: 12.6, c: 0.8, f: 10.0 },
        { id: `m-${Date.now()}-e2`, slot: 'dinner', name: 'Boiled Egg Whites', qty: '3 whites', kcal: 51, p: 10.8, c: 0.6, f: 0.3 }
      );
      state.recentFeed.unshift({
        kind: 'DIET',
        title: 'Dinner • Egg Omelette & Egg Whites',
        sub: '195 kcal • 23.4g P',
      });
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
    renderPhone();

    setTimeout(() => {
      const batch = state.flashQueue.splice(0, state.flashQueue.length);
      for (const entry of batch) {
        parseSimulatedGemma(entry);
      }
      state.syncing = false;
      state.lastSyncLabel = `Synced ${batch.length} log(s) just now`;
      state.lastSnippet = 'Synced! Q: 0';
      renderHandheld();
      renderPhone();
    }, 650);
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
      const save = makeEl('button', 'btn-sturdy btn-primary', 'Save');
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
      const save = makeEl('button', 'btn-sturdy btn-primary', 'Save');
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
      const save = makeEl('button', 'btn-sturdy btn-primary', 'Save Staple');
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
    el.navBtns.forEach((b) => {
      b.classList.toggle('active', b.dataset.tab === state.activeTab);
    });
    clearNode(el.phoneViewport);

    const totals = calcTotals();

    if (state.activeTab === 'sync') {
      const hdr = makeEl('div', 'phone-header');
      hdr.appendChild(makeEl('h2', '', 'ANJANEYA'));
      const gearBtn = makeEl('button', 'icon-btn', '');
      gearBtn.type = 'button';
      gearBtn.setAttribute('aria-label', 'Device and Model Settings');
      gearBtn.innerHTML =
        '<svg width="20" height="20" viewBox="0 0 24 24" fill="none"><circle cx="12" cy="12" r="3" stroke="#94A3B8" stroke-width="2"/><path d="M12 2v3M12 19v3M4.9 4.9l2.1 2.1M17 17l2.1 2.1M2 12h3M19 12h3M4.9 19.1L7 17M17 7l2.1-2.1" stroke="#94A3B8" stroke-width="2" stroke-linecap="round"/></svg>';
      gearBtn.onclick = () => {
        state.activeTab = 'settings';
        renderPhone();
      };
      hdr.appendChild(gearBtn);
      el.phoneViewport.appendChild(hdr);

      const syncCard = makeEl('div', 'm-card');
      const topRow = makeEl('div', 'm-row-between');
      const leftInfo = makeEl('div');
      leftInfo.appendChild(makeEl('div', '', 'Anjaneya-Fit Handheld'));
      leftInfo.appendChild(
        makeEl('div', 'panel-sub', `${state.flashQueue.length} queued • ${state.lastSyncLabel}`)
      );
      leftInfo.lastChild.style.marginBottom = '0';
      topRow.appendChild(leftInfo);
      topRow.appendChild(
        makeEl('span', `pill ${state.powerOn ? 'pill-emerald' : 'pill-amber'}`, state.powerOn ? 'BLE READY' : 'OFFLINE')
      );
      syncCard.appendChild(topRow);

      const syncBtn = makeEl(
        'button',
        'btn-sturdy btn-primary',
        state.syncing ? 'SYNCING & PARSING (GEMMA)...' : 'SYNC NOW'
      );
      syncBtn.type = 'button';
      syncBtn.style.minHeight = '56px';
      syncBtn.disabled = state.syncing || !state.powerOn;
      syncBtn.onclick = runSyncNow;
      syncCard.appendChild(syncBtn);
      el.phoneViewport.appendChild(syncCard);

      if (state.needsReview.length > 0) {
        const warn = makeEl('button', 'm-card m-card-warn');
        warn.type = 'button';
        const r = makeEl('div', 'm-row-between');
        r.style.width = '100%';
        r.appendChild(makeEl('span', '', `${state.needsReview.length} entry needs review — tap to fix`));
        r.appendChild(makeEl('span', 'pill pill-amber', 'FIX'));
        warn.appendChild(r);
        warn.onclick = () => openMealOrReviewEdit(state.needsReview[0], true);
        el.phoneViewport.appendChild(warn);
      }

      const kpiGrid = makeEl('div', 'kpi-two-col');
      const wCard = makeEl('div', 'm-card');
      wCard.appendChild(makeEl('span', 'pill pill-sky', 'WORKOUTS'));
      wCard.appendChild(makeEl('div', 'kpi-num', `${state.workouts.length} SETS`));
      const vol = state.workouts.reduce((sum, w) => sum + w.weightKg * w.reps, 0);
      wCard.appendChild(makeEl('div', 'panel-sub tabular', `${Math.round(vol)} kg volume`));
      wCard.lastChild.style.margin = '0';

      const mCard = makeEl('div', 'm-card');
      mCard.appendChild(makeEl('span', 'pill pill-emerald', 'NUTRITION'));
      mCard.appendChild(makeEl('div', 'kpi-num', `${Math.round(totals.kcal)} KCAL`));
      mCard.appendChild(
        makeEl('div', 'panel-sub tabular', `${totals.p.toFixed(0)}P • ${totals.c.toFixed(0)}C • ${totals.f.toFixed(0)}F`)
      );
      mCard.lastChild.style.margin = '0';

      kpiGrid.appendChild(wCard);
      kpiGrid.appendChild(mCard);
      el.phoneViewport.appendChild(kpiGrid);

      el.phoneViewport.appendChild(makeEl('div', 'panel-sub', 'RECENT SYNCED LOGS'));
      el.phoneViewport.lastChild.style.marginBottom = '0';
      for (const item of state.recentFeed.slice(0, 5)) {
        const fc = makeEl('div', 'm-card');
        const row = makeEl('div', 'm-row-between');
        const pillCls = item.kind === 'WORKOUT' ? 'pill-sky' : item.kind === 'DIET' ? 'pill-emerald' : 'pill-amber';
        row.appendChild(makeEl('span', `pill ${pillCls}`, item.kind));
        const txtCol = makeEl('div');
        txtCol.style.flex = '1';
        txtCol.appendChild(makeEl('div', '', item.title));
        txtCol.appendChild(makeEl('div', 'panel-sub', item.sub));
        txtCol.lastChild.style.margin = '0';
        row.appendChild(txtCol);
        fc.appendChild(row);
        el.phoneViewport.appendChild(fc);
      }
    } else if (state.activeTab === 'workouts') {
      const hdr = makeEl('div', 'phone-header');
      hdr.appendChild(makeEl('h2', '', 'WORKOUTS'));
      hdr.appendChild(makeEl('span', 'pill pill-sky', 'TODAY'));
      el.phoneViewport.appendChild(hdr);

      const grouped = new Map();
      for (const w of state.workouts) {
        if (!grouped.has(w.exercise)) grouped.set(w.exercise, []);
        grouped.get(w.exercise).push(w);
      }
      for (const [exercise, sets] of grouped.entries()) {
        const card = makeEl('div', 'm-card');
        const ch = makeEl('div', 'm-row-between');
        ch.appendChild(makeEl('strong', '', exercise));
        ch.appendChild(makeEl('span', 'pill pill-sky', `${sets.length} SETS`));
        card.appendChild(ch);
        for (const s of sets) {
          const row = makeEl('button', 'sub-row');
          row.type = 'button';
          row.appendChild(makeEl('span', '', `SET ${s.setNumber}`));
          row.appendChild(makeEl('strong', 'tabular', `${s.weightKg} kg`));
          row.appendChild(makeEl('strong', 'tabular', `${s.reps} reps`));
          row.appendChild(makeEl('span', 'pill pill-sky', 'EDIT'));
          row.onclick = () => openWorkoutEdit(s);
          card.appendChild(row);
        }
        el.phoneViewport.appendChild(card);
      }
    } else if (state.activeTab === 'meals') {
      const hdr = makeEl('div', 'phone-header');
      hdr.appendChild(makeEl('h2', '', 'MEALS & MACROS'));
      hdr.appendChild(makeEl('span', 'pill pill-emerald', 'DETERMINISTIC'));
      el.phoneViewport.appendChild(hdr);

      const sumCard = makeEl('div', 'm-card');
      sumCard.appendChild(makeEl('div', 'kpi-num', `${Math.round(totals.kcal)} kcal`));
      const row = makeEl('div', 'm-row-between tabular');
      row.appendChild(makeEl('span', '', `Protein: ${totals.p.toFixed(1)}g`));
      row.appendChild(makeEl('span', '', `Carbs: ${totals.c.toFixed(1)}g`));
      row.appendChild(makeEl('span', '', `Fat: ${totals.f.toFixed(1)}g`));
      sumCard.appendChild(row);
      el.phoneViewport.appendChild(sumCard);

      for (const slot of ['breakfast', 'lunch', 'dinner', 'snacks']) {
        const items = state.meals.filter((m) => m.slot === slot);
        if (items.length === 0) continue;
        const slotSum = items.reduce((a, b) => ({ kcal: a.kcal + b.kcal, p: a.p + b.p }), { kcal: 0, p: 0 });
        const card = makeEl('div', 'm-card');
        const ch = makeEl('div', 'm-row-between');
        ch.appendChild(makeEl('span', 'pill pill-emerald', slot.toUpperCase()));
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
      const addBtn = makeEl('button', 'btn-sturdy btn-primary', '+ ADD');
      addBtn.type = 'button';
      addBtn.onclick = () => openStapleModal(null);
      hdr.appendChild(addBtn);
      el.phoneViewport.appendChild(hdr);

      for (const st of state.staples) {
        const card = makeEl('button', 'm-card');
        card.type = 'button';
        card.style.textAlign = 'left';
        card.style.cursor = 'pointer';
        const ch = makeEl('div', 'm-row-between');
        ch.style.width = '100%';
        ch.appendChild(makeEl('span', 'pill pill-emerald', `"${st.trigger}"`));
        ch.appendChild(makeEl('span', '', 'EDIT'));
        card.appendChild(ch);
        card.appendChild(makeEl('div', '', st.definition));
        card.onclick = () => openStapleModal(st);
        el.phoneViewport.appendChild(card);
      }
    } else if (state.activeTab === 'settings') {
      const hdr = makeEl('div', 'phone-header');
      const backBtn = makeEl('button', 'btn-sturdy', '← BACK');
      backBtn.type = 'button';
      backBtn.onclick = () => {
        state.activeTab = 'sync';
        renderPhone();
      };
      hdr.appendChild(backBtn);
      hdr.appendChild(makeEl('h2', '', 'SETUP'));
      el.phoneViewport.appendChild(hdr);

      const llm = makeEl('div', 'm-card');
      const lh = makeEl('div', 'm-row-between');
      lh.appendChild(makeEl('strong', '', 'Gemma 4 E2B (.litertlm)'));
      lh.appendChild(makeEl('span', 'pill pill-emerald', state.modelLoaded ? 'LOADED' : 'MISSING'));
      llm.appendChild(lh);
      llm.appendChild(makeEl('div', 'panel-sub', 'Offline LiteRT-LM runtime • Moto G54 5G (12 GB RAM)'));
      llm.lastChild.style.margin = '0';
      el.phoneViewport.appendChild(llm);

      const ble = makeEl('div', 'm-card');
      const bh = makeEl('div', 'm-row-between');
      bh.appendChild(makeEl('strong', '', 'BLE Transport'));
      const toggleBtn = makeEl('button', 'btn-sturdy btn-amber', state.fakeBleEnabled ? 'SIMULATOR' : 'REAL BLE');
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

  el.navBtns.forEach((btn) => {
    btn.addEventListener('click', () => {
      state.activeTab = btn.dataset.tab;
      renderPhone();
    });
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
