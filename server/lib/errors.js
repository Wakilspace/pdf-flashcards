/** An error whose message is safe to show to the person using the app. */
export class UserError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

export const badReply = () =>
  new UserError(502, "The cards didn't come out right. Please try again.");
