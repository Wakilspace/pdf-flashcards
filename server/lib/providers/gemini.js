import { setTimeout as sleep } from 'node:timers/promises';
import { ApiError, GoogleGenAI } from '@google/genai';
import { z } from 'zod';
import { UserError, badReply } from '../errors.js';

// Both have a free tier. Free requests are often turned away when a model is
// busy, so the smaller, less crowded model is the backup, and gets a second try.
// The waits add up to less than the 3 minutes the app and Vercel allow.
const MODELS = [
  { model: 'gemini-3.8-flash', timeout: 20_000 },
  { model: 'gemini-3.5-flash-lite', timeout: 60_000 },
  { model: 'gemini-3.5-flash-lite', timeout: 60_000, pause: 3_000 },
];

export const hasKey = () => Boolean(process.env.GEMINI_API_KEY);

/** Tries each model in turn. Setting GEMINI_MODEL uses that model only. */
async function generate(request) {
  const chosen = process.env.GEMINI_MODEL;
  const models = chosen ? [{ model: chosen, timeout: 135_000 }] : MODELS;
  const ai = new GoogleGenAI({ apiKey: process.env.GEMINI_API_KEY });

  for (const [i, { model, timeout, pause = 0 }] of models.entries()) {
    if (pause) await sleep(pause);
    try {
      const config = { ...request.config, httpOptions: { timeout } };
      return await ai.models.generateContent({ ...request, model, config });
    } catch (error) {
      if (i === models.length - 1 || !worthAnotherModel(error)) throw error;
    }
  }
}

/** Busy, out of free quota, or too slow. A bad key would fail on every model. */
const worthAnotherModel = (error) =>
  !(error instanceof ApiError) || [429, 500, 503, 504].includes(error.status);

export async function ask({ system, source, request, schema }) {
  const parts =
    source.kind === 'pdf'
      ? [{ inlineData: { mimeType: 'application/pdf', data: source.data } }, { text: request }]
      : [{ text: `<source>\n${source.text}\n</source>\n\n${request}` }];

  const reply = await generate({
    contents: [{ role: 'user', parts }],
    config: {
      systemInstruction: system,
      maxOutputTokens: 16000,
      responseMimeType: 'application/json',
      responseJsonSchema: z.toJSONSchema(schema),
    },
  });

  const finish = reply.candidates?.[0]?.finishReason;
  if (reply.promptFeedback?.blockReason || (finish && !['STOP', 'MAX_TOKENS'].includes(finish))) {
    throw new UserError(422, "Gemini couldn't make cards from this material. Try different notes.");
  }
  try {
    return schema.parse(JSON.parse(reply.text));
  } catch {
    throw badReply();
  }
}

/** Turns an SDK error into a status and a message that gives nothing private away. */
export function describeError(error) {
  if (error instanceof ApiError) {
    // Google reports a wrong key as a plain 400, so look for its reason code.
    if (error.message.includes('API_KEY_INVALID') || error.status === 401) {
      return { status: 503, message: "The server's Gemini API key was rejected. Check the key." };
    }
    if (error.status === 403 || error.status === 404) {
      return { status: 503, message: "The server's Gemini key can't use this model." };
    }
    if (error.status === 429) {
      return {
        status: 429,
        message: "Gemini's free limit has been reached. Wait a minute, or try again tomorrow.",
      };
    }
    if (error.status === 503) {
      return { status: 502, message: 'Gemini is busy right now. Please try again in a minute.' };
    }
  }
  return { status: 502, message: "Gemini couldn't be reached. Please try again." };
}
