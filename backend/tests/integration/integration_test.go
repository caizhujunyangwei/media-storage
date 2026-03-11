package integration

import (
	"bytes"
	"encoding/json"
	"fmt"
	
	"mime/multipart"
	"net/http"
	"os"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
)

var (
	baseURL    = "http://localhost:8080/api"
	testToken  string
	testUserID = 999
)

type LoginResponse struct {
	Success bool `json:"success"`
	Data    struct {
		Token string `json:"token"`
		User  struct {
			ID       int    `json:"id"`
			Username string `json:"username"`
		} `json:"user"`
	} `json:"data"`
}

type APIResponse struct {
	Success bool        `json:"success"`
	Data    interface{} `json:"data"`
	Message string      `json:"message"`
}

func TestMain(m *testing.M) {
	if err := login(); err != nil {
		fmt.Printf("Failed to login: %v\n", err)
		os.Exit(1)
	}

	code := m.Run()
	cleanup()
	os.Exit(code)
}

func login() error {
	loginData := map[string]string{
		"username": "admin",
		"password": "admin123",
	}

	jsonData, _ := json.Marshal(loginData)
	resp, err := http.Post(baseURL+"/auth/login", "application/json", bytes.NewBuffer(jsonData))
	if err != nil {
		return err
	}
	defer resp.Body.Close()

	var loginResp LoginResponse
	if err := json.NewDecoder(resp.Body).Decode(&loginResp); err != nil {
		return err
	}

	if !loginResp.Success {
		return fmt.Errorf("login failed")
	}

	testToken = loginResp.Data.Token
	testUserID = loginResp.Data.User.ID
	return nil
}

func cleanup() {
	// 清理测试数据
	req, _ := http.NewRequest("GET", baseURL+"/files", nil)
	req.Header.Set("Authorization", "Bearer "+testToken)
	
	client := &http.Client{}
	resp, err := client.Do(req)
	if err != nil {
		return
	}
	defer resp.Body.Close()

	var apiResp APIResponse
	json.NewDecoder(resp.Body).Decode(&apiResp)
	
	// 实际清理逻辑略
}

func TestFullUploadFlow(t *testing.T) {
	assert := assert.New(t)
	
	// 测试小文件上传
	content := []byte("test file content")
	body := &bytes.Buffer{}
	writer := multipart.NewWriter(body)
	
	part, _ := writer.CreateFormFile("file", "test.txt")
	part.Write(content)
	writer.Close()

	req, _ := http.NewRequest("POST", baseURL+"/files/upload", body)
	req.Header.Set("Authorization", "Bearer "+testToken)
	req.Header.Set("Content-Type", writer.FormDataContentType())

	client := &http.Client{Timeout: 30 * time.Second}
	resp, err := client.Do(req)
	assert.NoError(err)
	defer resp.Body.Close()

	assert.Equal(http.StatusOK, resp.StatusCode)

	var apiResp APIResponse
	json.NewDecoder(resp.Body).Decode(&apiResp)
	assert.True(apiResp.Success)
}

func TestResumeUpload(t *testing.T) {
	assert := assert.New(t)
	
	// 初始化上传
	initData := map[string]interface{}{
		"filename":    "large_test.bin",
		"file_size":   104857600,
		"mime_type":   "application/octet-stream",
		"chunk_count": 10,
	}

	jsonData, _ := json.Marshal(initData)
	resp, err := http.Post(baseURL+"/files/upload/init", "application/json", bytes.NewBuffer(jsonData))
	assert.NoError(err)
	defer resp.Body.Close()

	var apiResp APIResponse
	json.NewDecoder(resp.Body).Decode(&apiResp)
	assert.True(apiResp.Success)
}

func TestVideoStreaming(t *testing.T) {
	assert := assert.New(t)
	
	// 先上传一个测试文件
	content := []byte("test video content")
	body := &bytes.Buffer{}
	writer := multipart.NewWriter(body)
	
	part, _ := writer.CreateFormFile("file", "test.mp4")
	part.Write(content)
	writer.Close()

	req, _ := http.NewRequest("POST", baseURL+"/files/upload", body)
	req.Header.Set("Authorization", "Bearer "+testToken)
	req.Header.Set("Content-Type", writer.FormDataContentType())

	client := &http.Client{}
	resp, err := client.Do(req)
	assert.NoError(err)
	defer resp.Body.Close()

	// 测试 Range 请求
	req, _ = http.NewRequest("GET", baseURL+"/files/1/preview", nil)
	req.Header.Set("Authorization", "Bearer "+testToken)
	req.Header.Set("Range", "bytes=0-100")

	resp, err = client.Do(req)
	assert.NoError(err)
	defer resp.Body.Close()

	assert.True(resp.StatusCode == http.StatusOK || resp.StatusCode == http.StatusPartialContent)
}
