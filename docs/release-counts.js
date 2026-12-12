'use strict';

// Shared with the private reporting proposal. This file only processes public release metadata.
function createGonixDownloadCounter() {
  const names = { 'gonix.zip': 'standard', 'gonix-winget.zip': 'winget' };
  const ids = new Set();
  const totals = { standard: 0, winget: 0 };

  return {
    add(releases) {
      if (!Array.isArray(releases)) throw new Error('Invalid releases');
      for (const release of releases) {
        if (release.draft) continue;
        if (!Array.isArray(release.assets)) throw new Error('Invalid release assets');
        for (const asset of release.assets) {
          if (!Object.prototype.hasOwnProperty.call(names, asset.name) || ids.has(asset.id)) continue;
          if (!Number.isSafeInteger(asset.id) || asset.id < 1 || !Number.isSafeInteger(asset.download_count) || asset.download_count < 0) {
            throw new Error('Invalid package count');
          }
          ids.add(asset.id);
          totals[names[asset.name]] += asset.download_count;
        }
      }
    },
    result() { return { ...totals, total: totals.standard + totals.winget }; }
  };
}
