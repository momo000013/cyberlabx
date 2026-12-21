/*
SYNOPSIS
    Lists SQL Server Agent jobs that failed in the last N days, with the failing step and its error message, plus enabled jobs that have no schedule.

DESCRIPTION
    Read-only. Reads msdb.dbo.sysjobhistory, msdb.dbo.sysjobs and msdb.dbo.sysjobschedules.
    - run_status 0 = failed, 1 = succeeded, 2 = retry, 3 = canceled
    - step_id 0 is the job outcome line; the real error is on the failing step (step_id > 0)
    - run_date / run_time are stored as integers; msdb.dbo.agent_datetime() converts them
    Change @days at the top. Job history is trimmed by the Agent (default 1000 rows in total,
    100 per job), so on a busy server old failures may already be gone.

    Requirements:
    SQL Server 2012 or later with SQL Server Agent. Membership of SQLAgentReaderRole in msdb, or sysadmin.

EXAMPLE
    sqlcmd -S CLX-SQL01 -E -i clx-agent-job-failures.sql

NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
*/
SET NOCOUNT ON;
DECLARE @days int = 7;

-- Failed steps in the window, newest first
SELECT  j.name                                              AS job_name,
        msdb.dbo.agent_datetime(h.run_date, h.run_time)     AS run_at,
        h.step_id,
        h.step_name,
        CASE h.run_status WHEN 0 THEN 'Failed' WHEN 2 THEN 'Retry' WHEN 3 THEN 'Canceled' END AS status,
        h.run_duration                                      AS duration_hhmmss,
        LEFT(h.message, 1000)                               AS message
FROM    msdb.dbo.sysjobhistory AS h
JOIN    msdb.dbo.sysjobs       AS j ON j.job_id = h.job_id
WHERE   h.run_status IN (0, 2, 3)
  AND   h.step_id > 0
  AND   msdb.dbo.agent_datetime(h.run_date, h.run_time) >= DATEADD(DAY, -@days, GETDATE())
ORDER BY run_at DESC;

-- Last outcome of every enabled job, to see what is failing right now
SELECT  j.name AS job_name,
        last_run.run_at,
        CASE last_run.run_status WHEN 0 THEN 'Failed' WHEN 1 THEN 'Succeeded' WHEN 2 THEN 'Retry' WHEN 3 THEN 'Canceled' ELSE 'Never ran' END AS last_outcome,
        SUSER_SNAME(j.owner_sid) AS owner
FROM    msdb.dbo.sysjobs AS j
OUTER APPLY (SELECT TOP (1) msdb.dbo.agent_datetime(h.run_date, h.run_time) AS run_at, h.run_status
             FROM msdb.dbo.sysjobhistory AS h
             WHERE h.job_id = j.job_id AND h.step_id = 0
             ORDER BY h.instance_id DESC) AS last_run
WHERE   j.enabled = 1
ORDER BY CASE WHEN last_run.run_status = 0 THEN 0 ELSE 1 END, j.name;

-- Enabled jobs with no schedule: they never run unless someone starts them
SELECT  j.name AS job_without_schedule
FROM    msdb.dbo.sysjobs AS j
WHERE   j.enabled = 1
  AND   NOT EXISTS (SELECT 1 FROM msdb.dbo.sysjobschedules AS s WHERE s.job_id = j.job_id);
