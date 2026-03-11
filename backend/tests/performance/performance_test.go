package performance

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"mime/multipart"
	"net/http"
	"os"
	"sync"
	"testing"
	"time"
)

var testToken = ""

func init() {
	// 获取测试 token
	loginData := map[string]string{
		"username": "admin",
		"password": "admin123",
	}

	jsonData, _ := json.Marshal(loginData)
	resp, err := http.Post("http://localhost:8080/api/auth/login", "application/json", bytes.NewBuffer(jsonData))
	if err == nil {
		defer resp.Body.Close()
		var result map[string]interface{}
		json.NewDecoder(resp.Body).Decode(&result)
		if data, ok := result["data"].(map[string]interface{}); ok {
			if token, ok := data["token"].(string); ok {
				testToken = token
			}
		}
	}
}

func TestLargeFileUpload(t *testing.T) {
	t.Skip("Skipping large file test in CI")
	
	// 创建一个大文件（10GB 测试）
	fileSize := int64(1024 * 1024 * 1024) // 1GB for testing
	chunkSize := int64(10 * 1024 * 1024)   // 10MB
	chunkCount := fileSize / chunkSize

	// 初始化上传
	initData := map[string]interface{}{
		"filename":    "large_test.bin",
		"file_size":   fileSize,
		"mime_type":   "application/octet-stream",
		"chunk_count": chunkCount,
	}

	jsonData, _ := json.Marshal(initData)
	resp, err := http.Post("http://localhost:8080/api/files/upload/init", "application/json", bytes.NewBuffer(jsonData))
	if err != nil {
		t.Fatalf("Failed to init upload: %v", err)
	}
	defer resp.Body.Close()

	var result map[string]interface{}
	json.NewDecoder(resp.Body).Decode(&result)
	uploadID := result["data"].(map[string]interface{})["upload_id"].(string)

	// 上传分片
	for i := 0; i < int(chunkCount); i++ {
		body := &bytes.Buffer{}
		writer := multipart.NewWriter(body)
		
		writer.WriteField("upload_id", uploadID)
		writer.WriteField("chunk_index", fmt.Sprintf("%d", i))
		
		part, _ := writer.CreateFormFile("chunk", fmt.Sprintf("chunk_%d", i))
		io.CopyN(part, bytes.NewReader(make([]byte, chunkSize)), chunkSize)
		writer.Close()

		req, _ := http.NewRequest("POST", "http://localhost:8080/api/files/upload/chunk", body)
		req.Header.Set("Authorization", "Bearer "+testToken)
		req.Header.Set("Content-Type", writer.FormDataContentType())

		resp, err := http.DefaultClient.Do(req)
		if err != nil {
			t.Fatalf("Failed to upload chunk %d: %v", i, err)
		}
		resp.Body.Close()
	}

	// 合并分片
	mergeData := map[string]string{"upload_id": uploadID}
	jsonData, _ = json.Marshal(mergeData)
	resp, err = http.Post("http://localhost:8080/api/files/upload/merge", "application/json", bytes.NewBuffer(jsonData))
	if err != nil {
		t.Fatalf("Failed to merge: %v", err)
	}
	defer resp.Body.Close()
}

func TestConcurrentUpload(t *testing.T) {
	concurrency := 100
	var wg sync.WaitGroup
	errors := make(chan error, concurrency)

	start := time.Now()

	for i := 0; i < concurrency; i++ {
		wg.Add(1)
		go func(index int) {
			defer wg.Done()

			content := []byte(fmt.Sprintf("concurrent test file %d", index))
			body := &bytes.Buffer{}
			writer := multipart.NewWriter(body)
			
			part, _ := writer.CreateFormFile("file", fmt.Sprintf("test_%d.txt", index))
			part.Write(content)
			writer.Close()

			req, _ := http.NewRequest("POST", "http://localhost:8080/api/files/upload", body)
			req.Header.Set("Authorization", "Bearer "+testToken)
			req.Header.Set("Content-Type", writer.FormDataContentType())

			resp, err := http.DefaultClient.Do(req)
			if err != nil {
				errors <- err
				return
			}
			defer resp.Body.Close()

			if resp.StatusCode != http.StatusOK {
				errors <- fmt.Errorf("unexpected status: %d", resp.StatusCode)
			}
		}(i)
	}

	wg.Wait()
	close(errors)

	elapsed := time.Since(start)
	
	if len(errors) > 0 {
		t.Errorf("Concurrent upload failed with %d errors", len(errors))
	}

	t.Logf("Concurrent upload: %d requests in %v", concurrency, elapsed)
}

func TestStreamingDownload(t *testing.T) {
	// 压力测试流式下载
	concurrency := 50
	var wg sync.WaitGroup

	for i := 0; i < concurrency; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()

			req, _ := http.NewRequest("GET", "http://localhost:8080/api/files/1/download", nil)
			req.Header.Set("Authorization", "Bearer "+testToken)

			resp, err := http.DefaultClient.Do(req)
			if err == nil {
				io.Copy(io.Discard, resp.Body)
				resp.Body.Close()
			}
		}()
	}

	wg.Wait()
}

func cleanupTestData() {
	// 清理测试数据
	os.RemoveAll("/data/media-storage/uploads/test_*")
	os.RemoveAll("/data/media-storage/chunks/*")
}
