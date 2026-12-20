const el = id => document.getElementById(id)
let register = false
let token = ''
let current = null
let ready = false
const drafts = new Map()

function notice(text = '', error = false) {
  el('status').textContent = text
  el('status').toggleAttribute('data-error', error)
}

function lock(busy) {
  for (const item of document.querySelectorAll('button,input,textarea,select')) {
    if (item.id === 'logout' || item.id === 'draft') continue
    item.disabled = busy
  }
  el('composer').hidden = !ready
  el('room').setAttribute('aria-busy', String(busy))
}

function mode(create) {
  register = create
  el('authTitle').textContent = create ? '创建账号' : '欢迎回来'
  el('enter').textContent = create ? '注册并进入' : '登录'
  el('mode').textContent = create ? '已有账号？去登录' : '没有账号？创建账号'
  el('password').autocomplete = create ? 'new-password' : 'current-password'
  el('password').value = ''
  notice()
}

function logout(reason = '') {
  current?.abort()
  current = null
  token = ''
  ready = false
  drafts.clear()
  for (const form of document.forms) form.reset()
  el('messages').replaceChildren()
  el('characters').replaceChildren()
  el('account').textContent = ''
  el('room').hidden = el('logout').hidden = true
  el('welcome').hidden = false
  el('editor').open = false
  mode(false)
  lock(false)
  notice(reason, !!reason)
  el('username').focus()
}

class Feedback extends Error {}

async function run(label, task) {
  if (current) return
  const controller = new AbortController()
  current = controller
  const { signal } = controller
  const timer = setTimeout(() => controller.abort(new Feedback('等待超时，请重新加载后确认进度。')), 120000)
  notice(label)
  lock(true)
  try {
    await task(signal)
    if (current === controller && !signal.aborted) notice()
  } catch (error) {
    if (current !== controller) return
    const failure = signal.reason || error
    notice(failure instanceof Feedback ? failure.message : '暂时无法连接，请检查网络后重试。', true)
  } finally {
    clearTimeout(timer)
    if (current === controller) {
      current = null
      lock(false)
    }
  }
}

async function request(path, signal, data) {
  const headers = {}
  if (token) headers.Authorization = 'Bearer ' + token
  if (data) headers['Content-Type'] = 'application/json'
  const response = await fetch('/api/' + path, {
    signal, headers, method: data ? 'POST' : 'GET',
    body: data ? JSON.stringify(data) : undefined, cache: 'no-store', redirect: 'error',
  })
  signal.throwIfAborted()
  if (response.status === 401) {
    if (token) logout('登录已过期，请重新登录。')
    throw new Feedback('用户名或密码错误，请检查后重试。')
  }
  if (response.status === 429) throw new Feedback('操作较频繁，请稍候再试。')
  if (response.status === 409) throw new Feedback('用户名已被使用，换一个名字或直接登录。')
  if (response.status === 422) throw new Feedback('请检查输入的内容和长度。')
  if (!response.ok) throw new Feedback('服务暂时不可用，请稍后重试。')
  return response
}

async function json(path, signal, data) {
  const value = await (await request(path, signal, data)).json()
  signal.throwIfAborted()
  return value
}

function bubble(role, text) {
  const line = document.createElement('p')
  line.className = role
  line.textContent = text
  el('messages').append(line)
  return line
}
function scroll() {
  const list = el('messages')
  list.scrollTop = list.scrollHeight
}

async function history(signal) {
  ready = false
  el('composer').hidden = true
  const id = el('characters').value
  el('messages').replaceChildren()
  el('draft').value = drafts.get(id) || ''
  if (!id) {
    el('editor').open = true
    bubble('hint', '创建你的第一个角色，写下你们相遇的场景。')
    return
  }
  const result = await json('chat/history?character_id=' + encodeURIComponent(id), signal)
  signal.throwIfAborted()
  for (const m of result.messages) bubble(m.role, m.content)
  if (!result.messages.length) bubble('hint', '还没有消息，打声招呼吧。')
  scroll()
  ready = true
}

async function characters(signal, preferred = el('characters').value) {
  const list = await json('characters', signal)
  signal.throwIfAborted()
  const options = list.map(c => new Option(c.name, c.id))
  el('characters').replaceChildren(...(options.length ? options : [new Option('还没有角色', '')]))
  if (list.some(c => c.id === preferred)) el('characters').value = preferred
  await history(signal)
}

el('mode').onclick = () => mode(!register)
el('logout').onclick = () => logout()
window.addEventListener('pagehide', () => logout())
el('reload').onclick = () => run('正在刷新…', characters)
el('characters').onchange = () => run('正在载入对话…', history)
el('draft').oninput = () => drafts.set(el('characters').value, el('draft').value)

el('auth').onsubmit = event => {
  event.preventDefault()
  const username = el('username').value.trim()
  if (username.length < 2) return notice('用户名至少需要两个字符。', true)
  run('正在验证账号…', async signal => {
    const account = await json(register ? 'auth/register' : 'auth/login', signal,
      { username, password: el('password').value })
    signal.throwIfAborted()
    el('password').value = ''
    token = account.token
    el('account').textContent = account.username
    el('welcome').hidden = true
    el('room').hidden = el('logout').hidden = false
    await characters(signal)
  })
}

el('create').onsubmit = event => {
  event.preventDefault()
  const name = el('nickname').value.trim()
  const raw = el('persona').value.trim()
  if (!name || !raw) return notice('请填写角色名和设定。', true)
  run('正在创建角色…', async signal => {
    const result = await json('characters', signal, { name, raw_content: raw })
    signal.throwIfAborted()
    el('create').reset()
    el('editor').open = false
    await characters(signal, result.id)
  })
}

// The existing endpoint emits one JSON data line per SSE frame.
async function stream(response, signal, line) {
  const reader = response.body.pipeThrough(new TextDecoderStream()).getReader()
  let buffer = ''
  try {
    while (true) {
      const { done, value } = await reader.read()
      signal.throwIfAborted()
      if (done) break
      buffer = (buffer + value).replaceAll('\r\n', '\n')
      let boundary
      while ((boundary = buffer.indexOf('\n\n')) !== -1) {
        const frame = buffer.slice(0, boundary)
        buffer = buffer.slice(boundary + 2)
        if (!frame.startsWith('data:')) continue
        const data = JSON.parse(frame.slice(5))
        if (data.type === 'error' && data.message === '体验模型今日调用已达上限') {
          throw new Feedback('体验模型今日调用已达上限，次日北京时间 08:00 恢复。')
        }
        if (data.type === 'error') throw new Feedback('回答生成失败，请先重新加载对话确认消息。')
        if (data.type === 'done' && line.textContent) return
        if (data.type === 'replace') line.textContent = data.content
        if (data.type === 'token') line.append(document.createTextNode(data.content))
        scroll()
      }
    }
    throw new Feedback('回答未完整送达，请重新加载对话确认。')
  } finally {
    await reader.cancel().catch(() => {})
    reader.releaseLock()
  }
}

el('composer').onsubmit = event => {
  event.preventDefault()
  const character = el('characters').value
  const message = el('draft').value.trim()
  if (!ready || !character || !message) return
  run('正在等待回复…', async signal => {
    const response = await request('chat/send', signal, { character_id: character, message })
    signal.throwIfAborted()
    el('messages').querySelector('.hint')?.remove()
    bubble('user', message)
    // Leave the next draft intact if typing continued while the server connected.
    if (el('draft').value.trim() === message) {
      el('draft').value = ''
      drafts.delete(character)
    }
    const answer = bubble('assistant', '')
    try {
      await stream(response, signal, answer)
    } catch (error) {
      if (answer.isConnected) {
        if (!answer.textContent) answer.remove()
        bubble('hint', '这条回复未完成。请先刷新对话，避免重复发送。')
        scroll()
      }
      throw error
    }
  })
}
lock(false)
