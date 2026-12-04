import type { Config } from './config.ts';
import type { Db } from './db.ts';
import { FailureLimiter } from './limiter.ts';
import { anthropicProvider, deepseekProvider, groqProvider, withFallback, type AiProvider } from './services/ai.ts';

export interface Ctx {
  db: Db;
  config: Config;
  now: () => number;
  /** Failed device activations, per client address. */
  activationLimiter: FailureLimiter;
  /** Failed vendor sign-ins. Blocking one address+email pair stops a stranger locking the real vendor out from elsewhere. */
  loginPairLimiter: FailureLimiter;
  loginIpLimiter: FailureLimiter;
  /** A high ceiling per email, so a spread-out guessing attack is still slowed. */
  loginEmailLimiter: FailureLimiter;
  /** The AI service, or null when no key is set. */
  ai: AiProvider | null;
}

export function makeCtx(db: Db, config: Config, now: () => number = Date.now): Ctx {
  return {
    db,
    config,
    now,
    activationLimiter: new FailureLimiter(10, 15 * 60_000, now),
    loginPairLimiter: new FailureLimiter(5, 15 * 60_000, now),
    loginIpLimiter: new FailureLimiter(20, 15 * 60_000, now),
    loginEmailLimiter: new FailureLimiter(100, 60 * 60_000, now),
    ai: buildAi(config),
  };
}

/** The first key, then any backups from [Config.aiExtra]. A backup on the same provider uses the same model; another provider uses its own default. */
function buildAi(config: Config): AiProvider | null {
  if (!config.aiApiKey) return null;
  const make = (provider: 'groq' | 'deepseek' | 'anthropic', key: string): AiProvider => {
    const model = provider === config.aiProvider && config.aiModel ? config.aiModel : undefined;
    return provider === 'groq' ? groqProvider(key, model ?? 'qwen/qwen3.8-27b')
      : provider === 'deepseek' ? deepseekProvider(key, model ?? 'deepseek-flash')
      : anthropicProvider(key, model ?? 'claude-haiku-5-5');
  };
  return withFallback([make(config.aiProvider ?? 'anthropic', config.aiApiKey), ...(config.aiExtra ?? []).map((e) => make(e.provider, e.key))]);
}
