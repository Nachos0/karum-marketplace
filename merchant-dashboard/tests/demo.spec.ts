import { expect, test } from '@playwright/test'

test('demo loads only local static files and needs no session', async ({page}) => {
  const unexpected: string[] = []
  page.on('request', request => {
    if (!['document','font','stylesheet','script'].includes(request.resourceType()) ||
        new URL(request.url()).origin !== 'http://127.0.0.1:4382') unexpected.push(request.url())
  })
  await page.goto('/')
  await expect(page.locator('h1')).toHaveText('متجر النخيل')
  await expect(page.locator('html')).toHaveAttribute('dir','rtl')
  await page.locator('.desk-period button').first().click()
  expect(unexpected).toEqual([])
  expect(await page.evaluate(() => localStorage.length)).toBe(0)
})

test('date ranges and comparison update the same sales data', async ({page}) => {
  await page.goto('/')
  await page.locator('summary').click()
  const totals = new Set()
  for (const [index, count] of [7,30,90,365].entries()) {
    await page.locator('.desk-period button').nth(index).click()
    await expect(page.locator('.desk-days tbody tr')).toHaveCount(count)
    totals.add(await page.locator('dd').first().innerText())
  }
  expect(totals.size).toBe(4)
  await page.getByRole('checkbox').uncheck()
  await expect(page.locator('.desk-days th')).toHaveCount(2)
  await page.getByRole('slider').press('Home')
  await expect(page.getByRole('slider')).toHaveValue('0')
})

test('filter, empty state and reset at phone width', async ({page}) => {
  await page.setViewportSize({width:320,height:750})
  await page.goto('/')
  const filter = page.getByRole('combobox')
  await filter.selectOption('Delivered')
  await expect(page.locator('.desk-orders tbody tr')).toHaveCount(2)
  await filter.selectOption('Cancelled')
  await expect(page.getByRole('status')).toBeVisible()
  await filter.selectOption('all')
  await expect(page.locator('.desk-orders tbody tr')).toHaveCount(5)
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBe(320)
})
