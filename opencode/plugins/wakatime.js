import { spawn } from 'node:child_process'
import { homedir } from 'node:os'
function sync() {
  const child = spawn('/usr/bin/python3', [homedir() + '/.wakatime/sync-agents.py'], { stdio: 'ignore', detached: true })
  child.on('error', () => {})
  child.unref()
}
export const WakaTime = async () => ({
  event: async ({ event }) => {
    if (event.type === 'session.idle' || event.type === 'session.created') sync()
  }
})
