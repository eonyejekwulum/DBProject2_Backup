require('dotenv').config();
const bcrypt=require('bcryptjs'); const db=require('./db');
(async()=>{ const [,,email,password,fname='Anna',lname='Johnson']=process.argv;
 if(!email||!password){console.error('Usage: npm run create-admin -- admin@example.com StrongPassword [First] [Last]');process.exit(1);}
 const conn=await db.getConnection(); try { await conn.beginTransaction(); const hash=await bcrypt.hash(password,12);
 const [r]=await conn.execute("INSERT INTO users(email,password_hash,fname,lname,role) VALUES(?,?,?,?, 'admin')",[email.toLowerCase(),hash,fname,lname]);
 await conn.execute('INSERT INTO admins(user_id) VALUES(?)',[r.insertId]); await conn.commit(); console.log(`Administrator created: ${email}`);
 }catch(e){await conn.rollback();throw e;}finally{conn.release();await db.end();}
})().catch(e=>{console.error(e.message);process.exit(1)});
