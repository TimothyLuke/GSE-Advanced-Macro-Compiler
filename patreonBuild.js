let _ = require("lodash");
let async = require("async");
const fs = require("fs");
var BuildVersion = false;
var BuildNumber = "";

function lines(text) {
  return text.split("\n");
}

function updateToc(path, filename, done) {
  fs.readFile(`.release/${path}/${filename}.toc`, "utf8", (err, data) => {
    if (err) {
      console.log(`Unable to read ${path}/${filename}`);
      console.error(err);
      return done(err);
    }
    var tocLines = lines(data);
    var tocIndex = _.findIndex(tocLines, function (o) {
      return o.startsWith("## Version:");
    });
    var version = `${tocLines[tocIndex]}-PatronBuild`.replace(
      /(\r\n|\n|\r)/gm,
      ""
    );
    
    // version = version.replace("3.2", "3.3.0-midnight-beta-0")

    tocLines[tocIndex] = version;
    if (!BuildVersion) {
      BuildVersion = version;
      console.log(`BuildVersion set to ${BuildVersion}`);
      var n = BuildVersion.split(" ");
      console.log(n);
      BuildNumber = n[n.length - 1];
    }

    fs.writeFile(
      `.release/${path}/${filename}.toc`,
      `${tocLines.join("\n")}`,
      (err) => {
        if (err) {
          return done(err);
        }
        console.log(`Updated ${path}/${filename}`);
        return done();
      }
    );
  });
}

// GSE_QoL is the patrons' and stays out of the public package (.pkgmeta
// `ignore:`). WoW 12.2 caps how many addons load, so it is not an addon of its
// own in the patron build: its files are copied into the release's GSE folder
// as the QoL module and listed at the end of GSE.toc, after GSE's own modules
// (GSE/API/Init.lua starts it with them). GSE_QoL.toc itself is not shipped;
// it is there for a development install, where GSE_QoL loads as an addon.
const QOL_FILES = ["Bootstrap.lua", "QoL.lua"];

function addExtras(done) {
  const destDir = `./.release/GSE/QoL`;
  fs.mkdirSync(destDir, { recursive: true });
  for (const file of QOL_FILES) {
    fs.copyFileSync(`./GSE_QoL/${file}`, `${destDir}/${file}`);
  }
  const tocPath = `./.release/GSE/GSE.toc`;
  fs.readFile(tocPath, "utf8", (err, data) => {
    if (err) {
      console.log(`[addExtras] cannot read ${tocPath}`);
      return done(err);
    }
    const eol = data.includes("\r\n") ? "\r\n" : "\n";
    const body = data.replace(/(\r\n|\n|\r)+$/, "");
    const qol = ["", "# QoL: the patrons' (patreonBuild.js)"].concat(
      QOL_FILES.map((file) => `QoL\\${file}`)
    );
    fs.writeFile(tocPath, body + eol + qol.join(eol) + eol, (err2) => {
      if (err2) return done(err2);
      console.log(`[addExtras] GSE_QoL folded into GSE as GSE/QoL`);
      return done();
    });
  });
}

function createArchive(done) {
  // archiver 8 dropped the `archiver("zip", …)` vending function and is
  // ESM-only, exposing per-format classes instead. Under CJS `require()` those
  // land as named exports on the module namespace, so construct ZipArchive
  // directly. (Dependabot #1972 bumped 5.3.1 → 8.0.0; the old call signature
  // threw "archiver is not a function" on the Patron build.)
  const { ZipArchive } = require("archiver");
  const output = fs.createWriteStream(`GSE-${BuildNumber}.zip`);
  const archive = new ZipArchive({
    zlib: { level: 9 }, // Sets the compression level.
  });

  output.on("close", function () {
    console.log(archive.pointer() + " total bytes");
    console.log(
      "archiver has been finalized and the output file descriptor has closed."
    );
    return done();
  });

  output.on("end", function () {
    console.log("Data has been drained");
  });
  archive.pipe(output);
  archive.directory(".release", false);

  archive.finalize();
}

function publishArchive(done) {
  const {
    EmbedBuilder,
    WebhookClient,
    AttachmentBuilder,
  } = require("discord.js");

  const hook = new WebhookClient({ url: process.env.DISCORD_WEBHOOK });

  // Direct image URL on GitHub raw — replaces the old forgecdn URL with
  // the same shape (no redirects, stable Content-Type: image/png). The
  // file is the one committed to this repo at GSE_GUI/Assets, so a
  // rebrand is "push a new logo, embed updates on the next build".
  // Point at GSE_Menu_Logo.png — the wide-finish wrench that reads better
  // at the embed-thumbnail size than the square dark icon does. Same
  // GitHub raw shape (direct image, no redirects) so Discord's embed
  // proxy is happy with it.
  const LOGO_URL = "https://raw.githubusercontent.com/TimothyLuke/GSE-Advanced-Macro-Compiler/master/GSE_GUI/Assets/GSE_Menu_Logo.png";

  const embed = new EmbedBuilder()
    .setAuthor({
      name: "GSE Updater",
      iconURL: LOGO_URL,
      url: "https://github.com/TimothyLuke/GSE-Advanced-Macro-Compiler",
    })
    .addFields({
      name: "New GSE Update",
      value: `${BuildNumber} Released`,
      inline: true,
    })
    .setColor("#00b0f4")
    .setThumbnail(LOGO_URL)
    .setTimestamp();

  var file = new AttachmentBuilder(`./GSE-${BuildNumber}.zip`);

  try {
    // username + avatarURL override the webhook's default identity per
    // message, so the bot's avatar matches the embed even if the webhook
    // was created with the old hex logo in the Discord server settings.
    hook.send({
      username: "GSE Build Bot",
      avatarURL: LOGO_URL,
      embeds: [embed],
      files: [file],
    }).then(function() {
      console.log('[pat] Discord webhook sent');
      return done();
    }).catch(function(err) {
      console.log('[pat] Discord webhook failed:', err.message);
      return done();
    });
  } catch (err) {
    console.log(err);
    return done(err);
  }
}

function deleteExistingZips(done) {
  fs.readdir(".release", (err, files) => {
    for (const file of files) {
      console.log(`Processing File .release/${file}`);
      if (file.endsWith("zip")) {
        // Move the original BigWigs zip to root so publish step can upload it too
        fs.renameSync(`.release/${file}`, `./${file}`);
        console.log(`Moved .release/${file} to ./${file}`);
        return done();
      }
      if (file.endsWith("json")) {
        return fs.unlink(`.release/${file}`, done);
      }
    }
    return done();
  });
}

function closeMessage(done) {
  console.log("Patron Build Complete");
  return done();
}

async.waterfall(
  [
    async.apply(updateToc, "GSE", "GSE"),
    async.apply(updateToc, "GSE_GUI", "GSE_GUI"),
    deleteExistingZips,
    addExtras,
    createArchive,
    publishArchive,
    closeMessage,
  ],
  function (err) {
    console.log(err);
  }
);
