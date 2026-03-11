import { test, expect } from '@playwright/test';

test.describe('媒体存储系统 E2E 测试', () => {
  test.beforeEach(async ({ page }) => {
    // 访问登录页面
    await page.goto('/login');
  });

  test('应该能够登录', async ({ page }) => {
    // 填写登录表单
    await page.fill('[name="username"]', 'admin');
    await page.fill('[name="password"]', 'admin123');
    
    // 提交登录
    await page.click('button[type="submit"]');
    
    // 等待跳转到首页
    await expect(page).toHaveURL('/');
  });

  test('应该显示文件列表页面', async ({ page }) => {
    // 先登录
    await page.fill('[name="username"]', 'admin');
    await page.fill('[name="password"]', 'admin123');
    await page.click('button[type="submit"]');
    await page.waitForURL('/');
    
    // 检查页面元素
    await expect(page.getByText('文件管理')).toBeVisible();
    await expect(page.getByText('上传文件')).toBeVisible();
  });

  test('应该能够上传文件', async ({ page }) => {
    // 先登录
    await page.fill('[name="username"]', 'admin');
    await page.fill('[name="password"]', 'admin123');
    await page.click('button[type="submit"]');
    await page.waitForURL('/');
    
    // 导航到上传页面
    await page.click('a[href="/upload"]');
    await page.waitForURL('/upload');
    
    // 创建测试文件
    const testFile = new Buffer.from('test file content');
    
    // 上传文件
    const fileInput = page.locator('input[type="file"]');
    await fileInput.setInputFiles({
      name: 'test.txt',
      mimeType: 'text/plain',
      buffer: testFile,
    });
    
    // 等待上传完成
    await expect(page.getByText('完成')).toBeVisible({ timeout: 10000 });
  });

  test('应该能够预览文件', async ({ page }) => {
    // 先登录并导航到首页
    await page.fill('[name="username"]', 'admin');
    await page.fill('[name="password"]', 'admin123');
    await page.click('button[type="submit"]');
    await page.waitForURL('/');
    
    // 点击文件列表中的文件（假设有文件）
    // 这里需要根据实际的文件列表结构来写
    const fileItem = page.locator('[data-testid="file-item"]').first();
    if (await fileItem.count() > 0) {
      await fileItem.click();
      
      // 检查预览窗口是否打开
      await expect(page.locator('[data-testid="file-preview"]')).toBeVisible();
    }
  });

  test('应该能够删除文件', async ({ page }) => {
    // 先登录并导航到首页
    await page.fill('[name="username"]', 'admin');
    await page.fill('[name="password"]', 'admin123');
    await page.click('button[type="submit"]');
    await page.waitForURL('/');
    
    // 选择文件并删除
    const deleteButton = page.locator('[data-testid="delete-file"]').first();
    if (await deleteButton.count() > 0) {
      await deleteButton.click();
      
      // 确认删除
      page.on('dialog', async (dialog) => {
        expect(dialog.type()).toBe('confirm');
        await dialog.accept();
      });
      
      // 等待删除完成
      await expect(page.getByText('删除成功')).toBeVisible({ timeout: 5000 });
    }
  });
});
