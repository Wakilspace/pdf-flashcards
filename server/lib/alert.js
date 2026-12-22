const TIMEOUT_MS = 3000;

/**
 * Tells the owner's phone, through ntfy, that someone is using the AI. Only the
 * live site sends alerts. They say nothing about the notes or who sent them,
 * because anyone who learns the topic name can read it. Never throws.
 */
export async function sendAlert({ count, isPdf }) {
  const topic = process.env.NTFY_TOPIC;
  if (!topic || !process.env.VERCEL) return;
  try {
    // The topic goes in the body, not the address, to keep it out of logs.
    const response = await fetch(process.env.NTFY_URL || 'https://ntfy.sh', {
      method: 'POST',
      body: JSON.stringify({
        topic,
        title: 'PDF Flashcards',
        message: `Someone is making a deck of up to ${count} cards from ${isPdf ? 'a PDF' : 'notes'}.`,
      }),
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    if (!response.ok) console.error('alert failed:', response.status);
  } catch (error) {
    console.error('alert failed:', error?.name);
  }
}
