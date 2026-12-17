import sys, subprocess
x,y,z,tx,ty,tz = sys.argv[1:7]
open('jobs_cam.lua','w').write(f'''return function(log)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(Vector3.new({x},{y},{z}), Vector3.new({tx},{ty},{tz}))
	task.wait(0.2)
	cam.CameraType = Enum.CameraType.Fixed
	return "ok"
end
''')
subprocess.run([sys.executable,'-I','run.py','jobs_cam.lua','30'])
