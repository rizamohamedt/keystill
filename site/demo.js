// An on-page preview only. No keyboard events or system input are intercepted.
const panel = document.querySelector('.panel');
const button = panel.querySelector('.start');
const state = panel.querySelector('#state');
const durations = panel.querySelector('.durations');
const remaining = panel.querySelector('.remaining');
const time = panel.querySelector('time');
const progress = panel.querySelector('progress');
const menuTime = document.querySelector('#menu-time');
let duration = 30;
let deadline;
let tick;

durations.addEventListener('click', event => {
  const choice = event.target.closest('[data-sec]');
  if (!choice) return;
  duration = Number(choice.dataset.sec);
  for (const option of durations.children) {
    option.setAttribute('aria-pressed', String(choice === option));
  }
});

function show(mode) {
  const running = mode === 'run';
  const done = mode === 'done';
  panel.dataset.state = mode;
  state.textContent = running ? 'Keyboard paused' : done ? 'Keyboard restored' : 'Clean keyboard';
  button.textContent = running ? 'Stop' : done ? 'Reset' : 'Start';
  durations.hidden = running || done;
  remaining.hidden = !running;
  if (!running) menuTime.textContent = '';
}

function updateTime() {
  clearTimeout(tick);
  const ms = deadline - Date.now();
  if (ms <= 0) return show('done');
  const seconds = Math.ceil(ms / 1000);
  time.textContent = Math.floor(seconds / 60) + ':' + String(seconds % 60).padStart(2, '0');
  menuTime.textContent = time.textContent;
  progress.value = seconds;
  tick = setTimeout(updateTime, ms - (seconds - 1) * 1000);
}

button.addEventListener('click', () => {
  clearTimeout(tick);
  if (panel.dataset.state === 'run') return show('done');
  if (panel.dataset.state === 'done') return show('idle');
  deadline = Date.now() + duration * 1000;
  progress.max = duration;
  show('run');
  updateTime();
});
document.addEventListener('visibilitychange', () => {
  if (!document.hidden && panel.dataset.state === 'run') updateTime();
});
panel.hidden = false;
