import { common } from '@kit.AbilityKit';
import { uniformTypeDescriptor } from '@kit.ArkData';
import { util } from '@kit.ArkTS';
import { fileIo as fs, fileUri } from '@kit.CoreFileKit';
import { systemShare } from '@kit.ShareKit';
import { icsFileName } from '../../data/IcsExporter';

export const SHARE_MENU_ANCHOR: string = 'sharePageActions';

/** 华为 Share Kit「通过分享面板发起分享」：文件用沙箱 URI，平板和二合一绑定菜单锚点。 */
export async function shareCalendar(context: common.UIAbilityContext, name: string, content: string): Promise<void> {
  const path: string = context.tempDir + '/' + icsFileName(name);
  const bytes: Uint8Array = new util.TextEncoder().encodeInto(content);
  const file: fs.File = await fs.open(path, fs.OpenMode.CREATE | fs.OpenMode.WRITE_ONLY | fs.OpenMode.TRUNC);
  try {
    if (await fs.write(file.fd, bytes.buffer) !== bytes.byteLength) {
      throw new Error('日历文件写入不完整');
    }
  } finally {
    await fs.close(file);
  }
  const data: systemShare.SharedData = new systemShare.SharedData({
    utd: uniformTypeDescriptor.UniformDataType.ICS,
    uri: fileUri.getUriFromPath(path)
  });
  await new systemShare.ShareController(data).show(context, { anchor: SHARE_MENU_ANCHOR });
}
