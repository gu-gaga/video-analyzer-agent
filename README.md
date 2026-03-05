# AI视频分析系统 - 项目报告

## 📋 项目概述

**项目名称**: AI视频分析系统
**开发语言**: 仓颉语言 + Python
**AI模型**: Google Gemini 3 Flash Preview
**版本**: 1.0.0
**架构**: 仓颉语言处理核心逻辑 + Python Flask提供Web服务
**最后更新**: 2026-03-04

---

## 🎯 项目简介

这是一个基于Google Gemini API的智能视频分析系统，采用仓颉语言 + Python Flask混合架构实现。

**核心特点**：
- 仓颉语言实现核心业务逻辑（视频上传、AI分析、智能搜索）
- Python Flask提供Web服务和用户界面
- 通过subprocess方式调用仓颉编译的可执行文件
- 充分发挥各语言优势的混合架构设计

---

## ✨ 核心功能

### 1. 视频上传与处理
- 支持多种视频格式（mp4, mov, avi, mkv等）
- 自动上传到Google Gemini API
- 实时处理状态反馈
- 最大支持500MB视频文件
- 等待视频处理完成（最长5分钟）

### 2. AI视频分析
- 基于视频内容的智能问答
- 使用Gemini 3 Flash Preview模型进行深度理解
- 支持复杂的视频理解任务
- 保持会话上下文

### 3. 智能搜索
- 使用Gemini AI进行智能搜索
- 提供详细、准确的信息
- 支持中英文搜索
- 结构化的搜索结果展示

### 4. Web交互界面
- 现代化响应式设计
- 实时消息展示
- 加载状态提示
- 友好的用户体验

---

## 🏗️ 技术架构

### 架构设计

```
┌─────────────┐
│   浏览器     │
└──────┬──────┘
       │ HTTP
       ↓
┌─────────────────┐
│  Python Flask   │
│  (server.py)    │
└──────┬──────────┘
       │ subprocess
       ↓
┌─────────────────┐
│  仓颉CLI工具     │
│  (agent.exe)    │
└──────┬──────────┘
       │ HTTP API
       ↓
┌─────────────────────────────┐
│  Google Gemini API          │
└─────────────────────────────┘
```

### 技术栈

**后端技术**:
- **仓颉语言 1.0.3+** - 核心业务逻辑实现
  - 视频上传处理
  - Gemini API调用
  - 智能搜索功能
- **Python 3.7+** - Web服务器
- **Flask** - Web框架

**AI服务**:
- **Google Gemini 3 Flash Preview** - 视频分析与智能搜索

**前端技术**:
- HTML5 + CSS3
- 原生JavaScript
- 响应式设计

**依赖库**:
- **httpclient4cj** - HTTP客户端库（仓颉）
- **upload4cj** - 文件上传库（仓颉）
- **stdx** - 仓颉标准扩展库
- **Flask** - Python Web框架

---

## 📁 项目结构

```
agent/
├── src/
│   └── app_cli.cj              # 仓颉命令行工具源码
├── target/                     # 编译产物（自动生成）
│   └── release/
│       ├── bin/
│       │   └── main.exe        # 编译后的可执行文件
│       ├── httpclient4cj/      # HTTP客户端库
│       └── upload4cj/          # 文件上传库
├── lib/                        # 运行时依赖库（DLL文件）
├── cangjie-stdx-windows-x64-1.0.0.1/  # 仓颉标准库
├── httpclient4cj/              # HTTP客户端库源码
├── upload4cj/                  # 文件上传库源码
├── .env                        # 环境变量配置
├── cjpm.toml                   # 仓颉项目配置
├── cjpm.lock                   # 依赖版本（自动生成）  
├── server.py                   # Python Flask服务器
├── agent.exe                   # 编译后的仓颉程序（从target复制）
├── requirements.txt            # Python依赖
└── README.md                   # 项目说明文档
```

---

## ⚙️ 配置说明

### 环境变量配置 (.env)

```bash
# Google Gemini API密钥（必需）
# 获取地址：https://aistudio.google.com/app/apikey
GOOGLE_API_KEY="your_api_key_here"

# HTTP代理设置（可选）
# 如果需要通过代理访问Google API，请配置
HTTP_PROXY=http://127.0.0.1:7890
HTTPS_PROXY=http://127.0.0.1:7890

# 服务器端口（可选，默认5000）
PORT=5000
```

### 项目配置 (cjpm.toml)

```toml
[package]
  name = "agent"
  description = "AI Video Analyzer - CLI Tool"
  version = "1.0.0"
  cjc-version = "1.0.3"
  output-type = "executable"
  main-file = "app_cli.cj"

[dependencies]
  httpclient4cj = { path = "D:/Cangjie/lib/httpclient4cj" }
  upload4cj = { path = "D:/Cangjie/lib/upload4cj" }

[target.x86_64-w64-mingw32]
  [target.x86_64-w64-mingw32.bin-dependencies]
    path-option = ["D:\\Users\\agent\\ai-video-analyzer\\cangjie-stdx-windows-x64-1.0.0.1\\dynamic\\stdx"]
```

---

## 🚀 使用方法

### 前置要求

1. **仓颉编译器** 1.0.3+
2. **Python** 3.7+
3. **Google Gemini API密钥** - 从 [Google AI Studio](https://aistudio.google.com/app/apikey) 获取

### 安装步骤

#### 1. 配置环境变量

创建 `.env` 文件并配置API密钥：

```bash
GOOGLE_API_KEY="your_api_key_here"
```

#### 2. 编译仓颉程序

```bash
# 编译项目
cjpm build

# 复制可执行文件到项目根目录
copy target\release\bin\main.exe agent.exe
```

#### 3. 配置DLL路径

确保所有依赖的DLL文件都在lib目录中，或者设置PATH环境变量：

```batch
set PATH=%PATH%;D:\Cangjie\Code\agent\lib
set PATH=%PATH%;D:\Cangjie\Code\agent\cangjie-stdx-windows-x64-1.0.0.1\dynamic\stdx
```

#### 4. 安装Python依赖

```bash
pip install flask
```

或使用requirements.txt：

```bash
pip install -r requirements.txt
```

#### 5. 启动服务器

```bash
python server.py
```

#### 6. 访问应用

打开浏览器访问: `http://localhost:5000`

---

## 💻 命令行使用

仓颉程序（agent.exe）支持三个命令：

### 1. 智能搜索

```bash
./agent.exe search "仓颉编程语言"
```

**输出示例**：
```json
{
  "success": true,
  "message": "仓颉是华为开发的编程语言..."
}
```

### 2. 上传视频

```bash
./agent.exe upload path/to/video.mp4
```

**输出示例**：
```json
{
  "success": true,
  "file_id": "files/abc123..."
}
```

### 3. 视频分析

```bash
./agent.exe chat "视频中有什么？" "files/abc123..."
```

**输出示例**：
```json
{
  "success": true,
  "message": "视频中显示了..."
}
```

---

## 🌐 API接口文档

### 1. 主页
- **端点**: `GET /`
- **描述**: 返回Web界面HTML
- **响应**: HTML页面

### 2. 上传视频
- **端点**: `POST /api/upload-video`
- **描述**: 上传视频文件到Gemini API
- **请求**:
  - Content-Type: `multipart/form-data`
  - Body: `video` (文件)
- **成功响应**:
```json
{
  "success": true,
  "file_id": "files/abc123...",
  "message": "视频上传成功"
}
```
- **错误响应**:
```json
{
  "success": false,
  "error": "错误信息"
}
```

### 3. 聊天对话
- **端点**: `POST /api/chat`
- **描述**: 基于视频内容进行问答
- **请求**:
```json
{
  "message": "视频中有什么？"
}
```
- **成功响应**:
```json
{
  "success": true,
  "message": "AI回答内容"
}
```

### 4. 网络搜索
- **端点**: `POST /api/search`
- **描述**: 使用Gemini AI进行智能搜索
- **请求**:
```json
{
  "message": "搜索关键词"
}
```
- **成功响应**:
```json
{
  "success": true,
  "message": "搜索结果"
}
```

---

## 🔧 核心代码说明

### 仓颉程序 (src/app_cli.cj)

**主要类**:

#### 1. Config - 配置管理类
```cangjie
class Config {
    public var apiKey: String

    public init() {
        // 从.env文件读取环境变量
        this.apiKey = getEnv("GOOGLE_API_KEY") ?? ""
    }
}
```

#### 2. SearchClient - 搜索客户端
```cangjie
class SearchClient {
    private let apiKey: String
    private let httpClient: HttpClient

    // 使用Gemini进行网络搜索
    public func search(query: String): String
}
```

#### 3. GeminiClient - Gemini API客户端
```cangjie
class GeminiClient {
    // 上传视频文件
    public func uploadVideo(filePath: String): String

    // 等待视频处理完成
    public func waitForProcessing(fileId: String, maxWaitSeconds: Int64): Bool

    // 分析视频内容
    public func analyzeVideo(fileId: String, query: String): String
}
```

**命令支持**:
- `upload <video_path>` - 上传视频
- `chat <message> <file_id>` - 聊天对话
- `search <query>` - 智能搜索

### Python服务器 (server.py)

**核心函数**:

#### call_agent - 调用仓颉程序
```python
def call_agent(command, *args):
    """通过subprocess调用agent.exe"""
    cmd = [AGENT_PATH, command] + list(args)
    result = subprocess.run(
        cmd,
        capture_output=True,
        text=True,
        timeout=300,
        encoding='utf-8'
    )
    return json.loads(result.stdout.strip())
```

**API路由**:
- `/` - 主页（返回HTML）
- `/api/upload-video` - 上传视频
- `/api/chat` - 聊天对话
- `/api/search` - 网络搜索

---

## 🛠️ 故障排除

### 常见问题

#### 1. 编译失败

**问题**: `error: can not find package 'httpclient4cj'`

**解决方案**:
- 检查cjpm.toml中的依赖路径是否正确
- 确保httpclient4cj和upload4cj库存在于指定路径

#### 2. DLL缺失

**问题**: `error while loading shared libraries: libupload4cj.dll`

**解决方案**:
```batch
# Windows - 设置PATH环境变量
set PATH=%PATH%;D:\Cangjie\Code\agent\lib
set PATH=%PATH%;D:\Cangjie\Code\agent\cangjie-stdx-windows-x64-1.0.0.1\dynamic\stdx
set PATH=%PATH%;D:\Cangjie\Code\agent\target\release\httpclient4cj
set PATH=%PATH%;D:\Cangjie\Code\agent\target\release\upload4cj
```

或者将所有DLL文件复制到lib目录中。

#### 3. API密钥错误

**问题**: `未找到 GOOGLE_API_KEY 环境变量`

**解决方案**:
1. 检查.env文件是否存在于项目根目录
2. 确认API密钥格式正确（去除引号）
3. 重启服务器

#### 4. 网络连接问题

**问题**: `ConnectException: connect to ... time out`

**解决方案**:
1. 检查网络连接，确保可以访问 generativelanguage.googleapis.com
2. 如果在中国大陆，需要配置代理：
```bash
# 在启动前设置环境变量
set HTTP_PROXY=http://127.0.0.1:7890
set HTTPS_PROXY=http://127.0.0.1:7890
```
3. 或在.env文件中配置代理
4. 检查防火墙设置

#### 5. 视频上传超时

**问题**: 视频上传或处理超时

**解决方案**:
1. 使用较小的视频文件测试（<10MB）
2. 检查网络连接速度
3. 增加超时时间（在server.py中修改timeout参数）

#### 6. agent.exe未找到

**问题**: `未找到仓颉程序`

**解决方案**:
```bash
# 重新编译并复制
cjpm build
copy target\release\bin\main.exe agent.exe
```

#### 7. JSON解析失败

**问题**: `JSON解析失败`

**解决方案**:
- 检查agent.exe的输出是否为有效的JSON格式
- 查看agent.exe的错误输出
- 确保.env文件配置正确

---

## 📊 性能特点

### 超时配置

**仓颉程序（agent.exe）**:
- **连接超时**: 60秒
- **读取超时**:
  - 搜索功能：120秒
  - 视频上传：300秒
- **写入超时**:
  - 搜索功能：120秒
  - 视频上传：300秒
- **视频处理等待**: 最长300秒（5分钟）

**Python服务器（server.py）**:
- **subprocess超时**: 300秒（5分钟）

### 文件限制
- **最大视频文件大小**: 500MB
- **支持的视频格式**: mp4, mov, avi, mkv等

---

## 🔐 安全建议

### 1. API密钥保护
- ❌ 不要提交.env到版本控制
- ✅ 使用环境变量管理密钥
- ✅ 定期轮换密钥
- ✅ 限制API密钥的访问权限

### 2. 输入验证
- ✅ 验证文件类型和大小
- ✅ 防止路径遍历攻击
- ✅ 限制请求频率
- ✅ 清理临时文件

### 3. 生产环境部署
- ✅ 使用HTTPS
- ✅ 配置SSL证书
- ✅ 使用Gunicorn等生产级WSGI服务器
- ✅ 配置防火墙规则

### 4. 访问控制
- 考虑添加用户认证
- 实现权限管理
- 记录审计日志

---

## 📝 开发指南

### 修改仓颉代码

1. 编辑 `src/app_cli.cj`
2. 运行编译命令：
```bash
cjpm build
```
3. 复制可执行文件：
```bash
copy target\release\bin\main.exe agent.exe
```
4. 重启Python服务器

### 修改Python代码

1. 编辑 `server.py`
2. 重启服务器（Ctrl+C 然后重新运行 `python server.py`）

### 添加新功能

1. **在仓颉程序中添加新命令**：
   - 在 `app_cli.cj` 的 `main` 函数中添加新的 `case` 分支
   - 实现相应的功能函数
   - 重新编译

2. **在Python服务器中添加新的API端点**：
   - 在 `server.py` 中添加新的路由函数
   - 调用 `call_agent()` 函数执行仓颉程序
   - 返回JSON响应

3. **在前端添加UI元素**：
   - 编辑 `server.py` 中的 `HTML_TEMPLATE`
   - 添加HTML元素和JavaScript代码

---

## 🎓 技术亮点

### 1. 混合架构设计
- **仓颉语言**处理核心业务逻辑（HTTP请求、JSON解析、API调用）
- **Python**提供Web服务和用户界面
- 通过**subprocess**实现进程间通信
- 充分发挥各语言优势

### 2. AI集成
- 深度集成Google Gemini 3 Flash Preview API
- 支持视频理解和智能搜索
- 提供自然语言交互
- 实时处理状态反馈

### 3. 现代化UI
- 响应式设计，适配各种屏幕尺寸
- 实时消息展示
- 加载状态提示
- 友好的用户体验

### 4. 可扩展性
- 模块化设计
- 清晰的接口定义
- 易于添加新功能
- 支持命令行和Web两种使用方式

---

## 🚀 部署建议

### 本地部署

**Windows**:
```batch
# 1. 编译仓颉程序
cjpm build
copy target\release\bin\main.exe agent.exe

# 2. 配置环境变量
# 编辑.env文件

# 3. 安装Python依赖
pip install -r requirements.txt

# 4. 启动服务器
python server.py
```

**Linux/Mac**:
```bash
# 1. 编译仓颉程序
cjpm build
cp target/release/bin/main agent

# 2. 配置环境变量
# 编辑.env文件

# 3. 安装Python依赖
pip3 install -r requirements.txt

# 4. 启动服务器
python3 server.py
```

### 生产环境部署

#### 使用Gunicorn（推荐）

```bash
# 安装Gunicorn
pip install gunicorn

# 启动服务（4个worker进程）
gunicorn -w 4 -b 0.0.0.0:5000 server:app
```

#### 使用Nginx反向代理

Nginx配置示例：

```nginx
server {
    listen 80;
    server_name your-domain.com;

    location / {
        proxy_pass http://127.0.0.1:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        # 增加超时时间（视频上传需要）
        proxy_read_timeout 300s;
        proxy_connect_timeout 300s;
    }
}
```

---

## 📄 许可证

MIT License

---

## 📞 联系方式

如有问题或建议，请通过以下方式联系：
- 项目地址: [GitHub仓库]
- 问题反馈: [Issues页面]

---

## 📅 更新日志

### v1.0.0 (2026-03-04)

- ✅ 初始版本发布
- ✅ 视频上传功能
- ✅ AI视频分析
- ✅ 智能搜索集成
- ✅ Web界面
- ✅ 命令行工具
- ✅ 仓颉 + Python 混合架构

---

**最后更新**: 2026-03-04
**文档版本**: 1.0.0
**架构**: 仓颉语言 + Python Flask