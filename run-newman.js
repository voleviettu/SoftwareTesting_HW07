#!/usr/bin/env node

/**
 * Newman Test Runner
 * Advanced script to run Postman collections with Newman
 */

const newman = require('newman');
const fs = require('fs');
const path = require('path');
const config = require('./newman.config.json');

// Command line arguments parsing
const args = process.argv.slice(2);
const options = {
  environment: 'local',
  collection: 'all',
  reportsDir: './newman-reports',
  verbose: false,
  bail: false
};

// Parse arguments
for (let i = 0; i < args.length; i++) {
  switch (args[i]) {
    case '-e':
    case '--environment':
      options.environment = args[++i];
      break;
    case '-c':
    case '--collection':
      options.collection = args[++i];
      break;
    case '-r':
    case '--reports':
      options.reportsDir = args[++i];
      break;
    case '-v':
    case '--verbose':
      options.verbose = true;
      break;
    case '-b':
    case '--bail':
      options.bail = true;
      break;
    case '-h':
    case '--help':
      showHelp();
      process.exit(0);
      break;
    default:
      console.error(`Unknown option: ${args[i]}`);
      showHelp();
      process.exit(1);
  }
}

function showHelp() {
  console.log(`
Newman Test Runner

Usage: node run-newman.js [OPTIONS]

Options:
  -e, --environment ENV    Environment to use (local, staging, production)
  -c, --collection COL     Collection to run (UC01, UC02, UC03, all)
  -r, --reports DIR        Reports directory (default: ./newman-reports)
  -v, --verbose            Verbose output
  -b, --bail               Stop on first failure
  -h, --help               Show this help

Examples:
  node run-newman.js                           # Run all collections in local environment
  node run-newman.js -e staging -c UC01       # Run UC01 in staging environment
  node run-newman.js -c all -v                # Run all collections with verbose output
`);
}

function createReportsDir() {
  if (!fs.existsSync(options.reportsDir)) {
    fs.mkdirSync(options.reportsDir, { recursive: true });
  }
}

function createEnvironmentFile() {
  const env = config.environments[options.environment];
  if (!env) {
    console.error(`Environment '${options.environment}' not found in config`);
    process.exit(1);
  }
  
  const envFile = path.join(options.reportsDir, 'environment.json');
  fs.writeFileSync(envFile, JSON.stringify(env, null, 2));
  return envFile;
}

function runCollection(collection) {
  return new Promise((resolve, reject) => {
    const envFile = createEnvironmentFile();
    const reportHtml = path.join(options.reportsDir, `${collection.name}-report.html`);
    const reportJson = path.join(options.reportsDir, `${collection.name}-results.json`);
    
    const newmanOptions = {
      collection: collection.path,
      environment: envFile,
      reporters: config.newman.reporters,
      reporter: {
        htmlextra: {
          export: reportHtml,
          title: `${collection.description} - ${options.environment.toUpperCase()}`,
          titleSize: config.newman['reporter-htmlextra-titleSize'],
          logs: config.newman['reporter-htmlextra-logs'],
          timestamp: config.newman['reporter-htmlextra-timestamp'],
          showOnlyFails: config.newman['reporter-htmlextra-showOnlyFails'],
          darkTheme: config.newman['reporter-htmlextra-darkTheme'],
          showEnvironmentData: config.newman['reporter-htmlextra-showEnvironmentData'],
          skipSensitiveData: config.newman['reporter-htmlextra-skipSensitiveData']
        },
        json: {
          export: reportJson
        }
      },
      timeoutRequest: config.newman['timeout-request'],
      delayRequest: config.newman['delay-request'],
      ignoreRedirects: config.newman['ignore-redirects'],
      insecure: config.newman.insecure,
      bail: options.bail
    };

    console.log(`\n🚀 Running ${collection.name} (${collection.description})`);
    console.log(`📁 Collection: ${collection.path}`);
    console.log(`🌍 Environment: ${options.environment}`);
    
    if (options.verbose) {
      console.log(`⚙️ Newman Options:`, JSON.stringify(newmanOptions, null, 2));
    }

    newman.run(newmanOptions, (err, summary) => {
      if (err) {
        console.error(`❌ Error running ${collection.name}:`, err);
        reject(err);
        return;
      }

      const stats = summary.run.stats;
      const failures = summary.run.failures;
      
      console.log(`\n📊 ${collection.name} Results:`);
      console.log(`   📝 Total Tests: ${stats.tests.total}`);
      console.log(`   ✅ Passed: ${stats.tests.total - stats.tests.failed}`);
      console.log(`   ❌ Failed: ${stats.tests.failed}`);
      console.log(`   🔍 Assertions: ${stats.assertions.total} (${stats.assertions.failed} failed)`);
      console.log(`   ⏱️ Duration: ${Math.round(summary.run.timings.completed - summary.run.timings.started)}ms`);
      console.log(`   📄 HTML Report: ${reportHtml}`);
      console.log(`   📋 JSON Results: ${reportJson}`);
      
      if (failures.length > 0) {
        console.log(`\n🚨 Failures in ${collection.name}:`);
        failures.forEach((failure, index) => {
          console.log(`   ${index + 1}. ${failure.error.test || failure.error.name}`);
          if (options.verbose) {
            console.log(`      ${failure.error.message}`);
          }
        });
      }

      resolve({
        collection: collection.name,
        stats: stats,
        failures: failures,
        reports: {
          html: reportHtml,
          json: reportJson
        }
      });
    });
  });
}

async function main() {
  console.log('🧪 Newman Test Runner Starting...');
  console.log(`🌍 Environment: ${options.environment}`);
  console.log(`📦 Collection(s): ${options.collection}`);
  console.log(`📁 Reports Directory: ${options.reportsDir}`);
  
  createReportsDir();
  
  // Determine which collections to run
  let collectionsToRun = [];
  if (options.collection === 'all') {
    collectionsToRun = config.collections;
  } else {
    const collection = config.collections.find(c => c.name.includes(options.collection));
    if (!collection) {
      console.error(`Collection '${options.collection}' not found`);
      process.exit(1);
    }
    collectionsToRun = [collection];
  }
  
  // Verify collection files exist
  for (const collection of collectionsToRun) {
    if (!fs.existsSync(collection.path)) {
      console.error(`Collection file not found: ${collection.path}`);
      process.exit(1);
    }
  }
  
  // Run collections
  const results = [];
  let totalFailures = 0;
  
  for (const collection of collectionsToRun) {
    try {
      const result = await runCollection(collection);
      results.push(result);
      totalFailures += result.stats.tests.failed;
    } catch (error) {
      console.error(`💥 Failed to run ${collection.name}:`, error.message);
      totalFailures++;
    }
  }
  
  // Generate summary
  console.log('\n' + '='.repeat(60));
  console.log('📋 FINAL SUMMARY');
  console.log('='.repeat(60));
  
  results.forEach(result => {
    const status = result.stats.tests.failed === 0 ? '✅' : '❌';
    console.log(`${status} ${result.collection}: ${result.stats.tests.total - result.stats.tests.failed}/${result.stats.tests.total} passed`);
  });
  
  console.log(`\n📊 Overall: ${results.length} collection(s) executed`);
  console.log(`🔍 Total Failures: ${totalFailures}`);
  console.log(`📁 Reports available in: ${options.reportsDir}`);
  
  // Exit with appropriate code
  if (totalFailures > 0) {
    console.log('\n💥 Some tests failed!');
    process.exit(1);
  } else {
    console.log('\n🎉 All tests passed!');
    process.exit(0);
  }
}

// Handle uncaught errors
process.on('uncaughtException', (error) => {
  console.error('💥 Uncaught Exception:', error);
  process.exit(1);
});

process.on('unhandledRejection', (reason, promise) => {
  console.error('💥 Unhandled Rejection at:', promise, 'reason:', reason);
  process.exit(1);
});

// Run main function
if (require.main === module) {
  main().catch(error => {
    console.error('💥 Main execution failed:', error);
    process.exit(1);
  });
}

module.exports = { runCollection, main };
