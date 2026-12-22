import Anthropic from '@anthropic-ai/sdk';
import { betaZodOutputFormat } from '@anthropic-ai/sdk/helpers/beta/zod';
import { UserError, badReply } from '../errors.js';

export const hasKey = () => Boolean(process.env.ANTHROPIC_API_KEY);

export async function ask({ system, source, request, schema }) {
  const content =
    source.kind === 'pdf'
      ? [
          {
            type: 'document',
            source: { type: 'base64', media_type: 'application/pdf', data: source.data },
          },
          { type: 'text', text: request },
        ]
      : [{ type: 'text', text: `<source>\n${source.text}\n</source>\n\n${request}` }];

  const reply = await new Anthropic().beta.messages.parse({
    model: process.env.CLAUDE_MODEL || 'claude-opus-5-6',
    max_tokens: 16000,
    system,
    messages: [{ role: 'user', content }],
    output_config: { effort: 'medium', format: betaZodOutputFormat(schema) },
    // If a safety filter wrongly declines a study topic, another model tries.
    betas: ['server-side-fallback-2026-07-01'],
    fallbacks: 'default',
  });

  if (reply.stop_reason === 'refusal') {
    throw new UserError(422, "Claude couldn't make cards from this material. Try different notes.");
  }
  if (reply.stop_reason !== 'end_turn' || !reply.parsed_output) throw badReply();
  return reply.parsed_output;
}

/** Turns an SDK error into a status and a message that gives nothing private away. */
export function describeError(error) {
  if (error instanceof Anthropic.AuthenticationError) {
    return { status: 503, message: "The server's Claude API key was rejected. Check the key." };
  }
  if (error instanceof Anthropic.PermissionDeniedError) {
    return { status: 503, message: "The server's Claude API key isn't allowed to use this model." };
  }
  if (error instanceof Anthropic.RateLimitError) {
    return { status: 429, message: 'Too many decks at once. Wait a minute and try again.' };
  }
  if (error instanceof Anthropic.BadRequestError) {
    return {
      status: 502,
      message: 'Claude turned the request down. If this keeps happening, check the account has credit.',
    };
  }
  if (error instanceof Anthropic.AnthropicError && !(error instanceof Anthropic.APIError)) {
    // The SDK raises this when the reply was cut off or isn't valid JSON.
    return badReply();
  }
  return { status: 502, message: "Claude couldn't be reached. Please try again." };
}
