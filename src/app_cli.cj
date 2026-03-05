package agent

/*
 * AI视频分析系统 - 仓颉语言命令行工具
 * 功能：视频上传、AI分析、智能对话、智能搜索
 * 使用方式：
 *   agent upload <video_path>        - 上传视频
 *   agent chat <message> <file_id>   - 聊天对话
 *   agent search <query>             - 智能搜索（使用Gemini API）
 */

import std.sync.*
import std.collection.*
import std.time.*
import std.fs.*
import std.io.*
import std.unicode.*
import stdx.encoding.json.*
import httpclient4cj.*
import upload4cj.*

// ==================== 配置管理 ====================

class Config {
    public var apiKey: String

    public init() {
        // 从环境变量读取配置
        this.apiKey = getEnv("GOOGLE_API_KEY") ?? ""

        if (this.apiKey.isEmpty()) {
            println("{\"success\": false, \"error\": \"未找到 GOOGLE_API_KEY 环境变量\"}")
            throw Exception("Missing API Key")
        }
    }

    private static func getEnv(key: String): ?String {
        // 简化的环境变量读取
        try {
            let content = String.fromUtf8(File.readFrom(Path(".env")))
            let lines = content.split('\n')
            for (line in lines) {
                if (line.startsWith(key)) {
                    let parts = line.split('=')
                    if (parts.size >= 2) {
                        // 移除引号
                        var value = parts[1].trim()
                        if (value.startsWith("\"") && value.endsWith("\"") && value.size >= 2) {
                            value = value[1..value.size-1]
                        }
                        return value
                    }
                }
            }
        } catch (e: Exception) {
            // 忽略错误
        }
        return None
    }
}

// ==================== 网络搜索客户端 ====================

class SearchClient {
    private let apiKey: String
    private let httpClient: HttpClient
    private let baseUrl: String = "https://generativelanguage.googleapis.com/v1beta"

    public init(apiKey: String) {
        this.apiKey = apiKey
        // 增加超时时间：连接60秒，读取120秒，写入120秒
        this.httpClient = HttpClient.builder()
            .connectTimeout(60 * Duration.second)
            .readTimeout(120 * Duration.second)
            .writeTimeout(120 * Duration.second)
            .build()
    }

    // 使用Gemini进行网络搜索
    public func search(query: String): String {
        try {
            let url = "${baseUrl}/models/gemini-3-flash-preview:generateContent?key=${apiKey}"

            // 构建搜索提示词
            let searchPrompt = """
请帮我搜索并回答以下问题：${query}

请提供详细、准确的信息，包括：
1. 核心概念或定义
2. 相关的重要信息
3. 如果适用，提供一些具体的例子或应用场景

请用中文回答。
"""

            // 构建请求体
            let requestBody = buildSearchRequest(searchPrompt)

            let request = Request.builder()
                .url(url)
                .post(RealRequestBody.create(MediaType.parse("application/json"), requestBody))
                .header("Content-Type", ["application/json"])
                .build()

            let response = httpClient.newCall(request).execute()

            if (response.isSuccess()) {
                let responseBody = response.getBody()
                match (responseBody) {
                    case Some(body) =>
                        let jsonStr = body.getString()
                        return extractTextFromResponse(jsonStr)
                    case None =>
                        return "搜索失败：响应为空"
                }
            } else {
                return "搜索失败：HTTP ${response.getCode()}"
            }
        } catch (e: Exception) {
            return "搜索出错: ${e}"
        }
    }

    // 构建搜索请求
    private func buildSearchRequest(query: String): String {
        return """
        {
            "contents": [{
                "parts": [{
                    "text": "${escapeJson(query)}"
                }]
            }]
        }
        """
    }

    // 从响应中提取文本
    private func extractTextFromResponse(jsonStr: String): String {
        try {
            let json = JsonValue.fromStr(jsonStr)
            match (json) {
                case obj: JsonObject =>
                    let candidates = obj.get("candidates")
                    match (candidates) {
                        case Some(arr: JsonArray) =>
                            if (arr.size() > 0) {
                                let first = arr[0]
                                match (first) {
                                    case candidate: JsonObject =>
                                        let content = candidate.get("content")
                                        match (content) {
                                            case Some(contentObj: JsonObject) =>
                                                let parts = contentObj.get("parts")
                                                match (parts) {
                                                    case Some(partsArr: JsonArray) =>
                                                        if (partsArr.size() > 0) {
                                                            let part = partsArr[0]
                                                            match (part) {
                                                                case partObj: JsonObject =>
                                                                    let text = partObj.get("text")
                                                                    match (text) {
                                                                        case Some(textStr: JsonString) =>
                                                                            return textStr.getValue()
                                                                        case _ => ()
                                                                    }
                                                                case _ => ()
                                                            }
                                                        }
                                                    case _ => ()
                                                }
                                            case _ => ()
                                        }
                                    case _ => ()
                                }
                            }
                        case _ => ()
                    }
                case _ => ()
            }
        } catch (e: Exception) {
            return "解析响应失败: ${e}"
        }

        return "未能提取响应文本"
    }

    // 转义JSON字符串
    private func escapeJson(str: String): String {
        return str
            .replace("\\", "\\\\")
            .replace("\"", "\\\"")
            .replace("\n", "\\n")
            .replace("\r", "\\r")
            .replace("\t", "\\t")
    }
}

// ==================== Gemini API 客户端 ====================

class GeminiClient {
    private let apiKey: String
    private let httpClient: HttpClient
    private let baseUrl: String = "https://generativelanguage.googleapis.com/v1beta"

    public init(apiKey: String) {
        this.apiKey = apiKey
        // 增加超时时间：连接60秒，读取300秒（视频上传需要更长时间），写入300秒
        this.httpClient = HttpClient.builder()
            .connectTimeout(60 * Duration.second)
            .readTimeout(300 * Duration.second)
            .writeTimeout(300 * Duration.second)
            .build()
    }

    // 上传视频文件
    public func uploadVideo(filePath: String): String {
        let url = "${baseUrl}/files?key=${apiKey}"

        // 读取视频文件
        let fileData = File.readFrom(Path(filePath))

        // 构建multipart请求
        let timestamp = DateTime.now().toUnixTimeStamp()
        let boundary = "----WebKitFormBoundary${timestamp}"
        var body = ArrayList<UInt8>()

        // 添加边界和头部
        for (b in "--${boundary}\r\n".toArray()) {
            body.add(b)
        }
        for (b in "Content-Disposition: form-data; name=\"file\"; filename=\"video.mp4\"\r\n".toArray()) {
            body.add(b)
        }
        for (b in "Content-Type: video/mp4\r\n\r\n".toArray()) {
            body.add(b)
        }
        // 添加文件数据
        for (b in fileData) {
            body.add(b)
        }
        // 添加结束边界
        for (b in "\r\n--${boundary}--\r\n".toArray()) {
            body.add(b)
        }

        let request = Request.builder()
            .url(url)
            .method("POST", body: RealRequestBody.create(MediaType.parse("multipart/form-data"), body.toArray()))
            .header("Content-Type", ["multipart/form-data; boundary=${boundary}"])
            .build()

        let response = httpClient.newCall(request).execute()

        if (response.isSuccess()) {
            let responseBody = response.getBody()
            match (responseBody) {
                case Some(body) =>
                    let jsonStr = body.getString()
                    let json = JsonValue.fromStr(jsonStr)
                    // 解析返回的file ID
                    return extractFileId(json)
                case None =>
                    throw Exception("Empty response body")
            }
        } else {
            throw Exception("Upload failed: ${response.getCode()}")
        }
    }

    // 等待视频处理完成
    public func waitForProcessing(fileId: String, maxWaitSeconds: Int64): Bool {
        let startTime = DateTime.now().toUnixTimeStamp()

        while (true) {
            let status = getFileStatus(fileId)

            if (status == "ACTIVE") {
                return true
            } else if (status == "FAILED") {
                return false
            }

            let currentTime = DateTime.now().toUnixTimeStamp()
            if (currentTime - startTime > maxWaitSeconds * Duration.second) {
                return false
            }

            sleep(2 * Duration.second)
        }

        return false
    }

    // 获取文件处理状态
    private func getFileStatus(fileId: String): String {
        let url = "${baseUrl}/${fileId}?key=${apiKey}"

        let request = Request.builder()
            .url(url)
            .get()
            .build()

        let response = httpClient.newCall(request).execute()

        if (response.isSuccess()) {
            let responseBody = response.getBody()
            match (responseBody) {
                case Some(body) =>
                    let jsonStr = body.getString()
                    let json = JsonValue.fromStr(jsonStr)
                    return extractStatus(json)
                case None =>
                    return "UNKNOWN"
            }
        }

        return "UNKNOWN"
    }

    // 分析视频内容
    public func analyzeVideo(fileId: String, query: String): String {
        let url = "${baseUrl}/models/gemini-3-flash-preview:generateContent?key=${apiKey}"

        // 构建请求体
        let requestBody = buildAnalyzeRequest(fileId, query)

        let request = Request.builder()
            .url(url)
            .post(RealRequestBody.create(MediaType.parse("application/json"), requestBody))
            .header("Content-Type", ["application/json"])
            .build()

        let response = httpClient.newCall(request).execute()

        if (response.isSuccess()) {
            let responseBody = response.getBody()
            match (responseBody) {
                case Some(body) =>
                    let jsonStr = body.getString()
                    return extractTextFromResponse(jsonStr)
                case None =>
                    return "分析失败：响应为空"
            }
        } else {
            return "分析失败：HTTP ${response.getCode()}"
        }
    }

    // 辅助函数：构建分析请求
    private func buildAnalyzeRequest(fileId: String, query: String): String {
        return """
        {
            "contents": [{
                "parts": [
                    {
                        "fileData": {
                            "fileUri": "https://generativelanguage.googleapis.com/v1beta/${fileId}",
                            "mimeType": "video/mp4"
                        }
                    },
                    {
                        "text": "${escapeJson(query)}"
                    }
                ]
            }]
        }
        """
    }

    // 辅助函数：从JSON中提取文件ID
    private func extractFileId(json: JsonValue): String {
        match (json) {
            case obj: JsonObject =>
                let nameValue = obj.get("name")
                match (nameValue) {
                    case Some(v) =>
                        match (v) {
                            case str: JsonString => return str.getValue()
                            case _ => throw Exception("Invalid file ID format")
                        }
                    case None => throw Exception("No file ID in response")
                }
            case _ => throw Exception("Invalid JSON response")
        }
    }

    // 辅助函数：从JSON中提取状态
    private func extractStatus(json: JsonValue): String {
        match (json) {
            case obj: JsonObject =>
                let stateValue = obj.get("state")
                match (stateValue) {
                    case Some(v) =>
                        match (v) {
                            case str: JsonString => return str.getValue()
                            case _ => return "UNKNOWN"
                        }
                    case None => return "UNKNOWN"
                }
            case _ => return "UNKNOWN"
        }
    }

    // 辅助函数：从响应中提取文本
    private func extractTextFromResponse(jsonStr: String): String {
        try {
            let json = JsonValue.fromStr(jsonStr)
            match (json) {
                case obj: JsonObject =>
                    let candidates = obj.get("candidates")
                    match (candidates) {
                        case Some(arr: JsonArray) =>
                            if (arr.size() > 0) {
                                let first = arr[0]
                                match (first) {
                                    case candidate: JsonObject =>
                                        let content = candidate.get("content")
                                        match (content) {
                                            case Some(contentObj: JsonObject) =>
                                                let parts = contentObj.get("parts")
                                                match (parts) {
                                                    case Some(partsArr: JsonArray) =>
                                                        if (partsArr.size() > 0) {
                                                            let part = partsArr[0]
                                                            match (part) {
                                                                case partObj: JsonObject =>
                                                                    let text = partObj.get("text")
                                                                    match (text) {
                                                                        case Some(textStr: JsonString) =>
                                                                            return textStr.getValue()
                                                                        case _ => ()
                                                                    }
                                                                case _ => ()
                                                            }
                                                        }
                                                    case _ => ()
                                                }
                                            case _ => ()
                                        }
                                    case _ => ()
                                }
                            }
                        case _ => ()
                    }
                case _ => ()
            }
        } catch (e: Exception) {
            return "解析响应失败: ${e}"
        }

        return "未能提取响应文本"
    }

    // 辅助函数：转义JSON字符串
    public func escapeJson(str: String): String {
        return str
            .replace("\\", "\\\\")
            .replace("\"", "\\\"")
            .replace("\n", "\\n")
            .replace("\r", "\\r")
            .replace("\t", "\\t")
    }
}

// ==================== 主程序入口 ====================

main(args: Array<String>): Int64 {
    if (args.size < 1) {
        println("{\"success\": false, \"error\": \"用法: agent <command> [args...]\"}")
        return 1
    }

    let command = args[0]

    try {
        // 加载配置
        let config = Config()
        let gemini = GeminiClient(config.apiKey)
        let search = SearchClient(config.apiKey)

        match (command) {
            case "upload" =>
                if (args.size < 2) {
                    println("{\"success\": false, \"error\": \"缺少视频路径\"}")
                    return 1
                }
                let videoPath = args[1]

                // 上传视频
                let fileId = gemini.uploadVideo(videoPath)

                // 等待处理完成
                let success = gemini.waitForProcessing(fileId, 300)

                if (success) {
                    println("{\"success\": true, \"file_id\": \"${fileId}\"}")
                } else {
                    println("{\"success\": false, \"error\": \"视频处理失败或超时\"}")
                }

            case "chat" =>
                if (args.size < 3) {
                    println("{\"success\": false, \"error\": \"缺少消息或文件ID\"}")
                    return 1
                }
                let message = args[1]
                let fileId = args[2]

                // 分析视频
                let reply = gemini.analyzeVideo(fileId, message)

                println("{\"success\": true, \"message\": \"${gemini.escapeJson(reply)}\"}")

            case "search" =>
                if (args.size < 2) {
                    println("{\"success\": false, \"error\": \"缺少搜索关键词\"}")
                    return 1
                }
                let query = args[1]

                // 执行搜索
                let result = search.search(query)

                println("{\"success\": true, \"message\": \"${gemini.escapeJson(result)}\"}")

            case _ =>
                println("{\"success\": false, \"error\": \"未知命令: ${command}\"}")
                return 1
        }

    } catch (e: Exception) {
        println("{\"success\": false, \"error\": \"${e}\"}")
        return 1
    }

    return 0
}
