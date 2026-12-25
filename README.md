# 夜话 · AI 角色对话

为一个人物写下背景、性格和说话习惯，再用连续对话探索故事。夜话把角色设定、对话历史和长期记忆分开管理，便于在不同角色之间切换，也能把多个角色放进同一段剧情。

[受邀体验单聊](http://123.57.92.56:8000/play/) · [Flutter 客户端](frontend/README.md) · [服务端接口](backend/app/api/)

## 体验一段对话

在本地网页创建账号，展开「新建角色」并输入角色名。试着将人物设定写成一条可观察的行为规则。

> 你是旧书店的店主，喜欢从书页上的批注猜测读者的故事。每次推荐一本书前，先问清来访者在寻找什么。

点击「创建并开始聊天」，发送「我在一本旧书里看到一张没有署名的便条」。切换角色后再切回来，查看先前的聊天记录。网页提供单聊，群聊和语音交互可通过 Flutter 客户端体验。

## 本地启动

需要 Docker 和带 Compose 插件的命令行。首次使用时，从仓库根目录复制配置模板。

```sh
cp backend/.env.example backend/.env
```

在 `backend/.env` 中设置以下参数。仓库示例中的相对数据库路径适合直接运行 Python，Compose 部署时应改为卷内路径。

| 参数 | 用途 |
|---|---|
| `LLM_BASE_URL`、`LLM_API_KEY`、`LLM_MODEL` | 兼容 OpenAI 的接口地址、个人密钥和对话模型 |
| `DISTILL_MODEL`、`LLM_FALLBACK_MODEL` | 指定服务商提供的记忆提炼模型与备用对话模型 |
| `DB_PATH=/data/roleplay.db` | 将 SQLite 数据库保存在 Compose 的持久卷中 |
| `REGISTRATION_OPEN` | 本地首次注册时设为 `true`，设为 `false` 后仅已有账号可登录 |
| `LLM_DAILY_LIMIT` | 模型调用额度，公开部署前应设定合适的上限 |

```sh
docker compose up -d --build
docker compose ps
```

访问 [本地单聊](http://127.0.0.1:18000/play/) 或检查 [服务状态](http://127.0.0.1:18000/health)。用 `docker compose logs -f backend` 查看服务日志，`docker compose stop` 停止服务。受邀用户可通过 HTTP 入口体验单聊，请使用体验专用密码和虚构的角色素材。

## 技术实现

- **单聊** · [网页客户端](backend/app/play/play.js) 通过 FastAPI 完成登录与角色选择。[会话服务](backend/app/services/chat_service.py) 组织模型上下文，并将回复返回客户端。
- **记忆** · [记忆服务](backend/app/services/memory_service.py) 与[提炼服务](backend/app/services/distill_service.py) 配合，在有限上下文中使用角色资料、摘要、相关记忆和近期对话。
- **群聊** · [群聊服务](backend/app/services/group_service.py) 选择参与回复的角色，通过 WebSocket 与客户端同步消息。成员上限和每轮发言人数可配置。
- **存储与访问** · FastAPI 后端通过 SQLite 保存账号、角色与会话。对话内容可能发往配置的模型服务，部署时应保护数据卷、令牌和模型密钥。
