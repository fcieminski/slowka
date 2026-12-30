import { ApiError } from './api.js';
import { EVENTS, HTTP } from './constants.js';
import { showFailure } from './notice.js';

export async function attempt(action) {
  try {
    return await action();
  } catch (error) {
    if (!(error instanceof ApiError)) throw error;
    if (error.status === HTTP.UNAUTHORIZED) window.dispatchEvent(new Event(EVENTS.SIGNED_OUT));
    else showFailure(error.message);
    return undefined;
  }
}

export async function succeeds(action) {
  const isDone = await attempt(async () => {
    await action();
    return true;
  });
  return isDone === true;
}
